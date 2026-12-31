package com.sillycrap.childai;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicLong;

public final class ChildLocalAIPlugin extends GodotPlugin {
    private static final long MAX_MODEL_BYTES=1350L*1024L*1024L;
    private static final long MIN_MODEL_BYTES=8L*1024L*1024L;
    private static final long MEMORY_RESERVE=768L*1024L*1024L;
    private static final int PICK_REQUEST=0x51C1;
    private static final int MAX_REPLY=600;
    private static final boolean NATIVE_LOADED;
    static {
        boolean ready=false;
        try { System.loadLibrary("child_local_ai"); ready=true; }
        catch (LinkageError ignored) {}
        NATIVE_LOADED=ready;
    }
    private static native byte[] nativeGenerate(long ticket, String path, byte[][] roles, byte[][] contents);
    private static native void nativeCancel(long ticket);
    private static native boolean nativeProbe(String path);

    private final ExecutorService executor=Executors.newSingleThreadExecutor();
    private final ScheduledExecutorService watchdog=Executors.newSingleThreadScheduledExecutor();
    private static final AtomicLong NEXT_TICKET=new AtomicLong();
    private Operation active;
    private Integer pickerSerial;
    private boolean paused, destroyed;

    private static final class Operation {
        final int serial; final long ticket; final boolean status, importing;
        volatile boolean cancelled;
        Future<?> work, deadline;
        Operation(int serial,long ticket,boolean status,boolean importing) {
            this.serial=serial; this.ticket=ticket; this.status=status; this.importing=importing;
        }
        void stop() {
            cancelled=true;
            if(NATIVE_LOADED && !importing && !status) nativeCancel(ticket);
            if(work!=null) work.cancel(true);
            if(deadline!=null) deadline.cancel(false);
        }
    }
    public ChildLocalAIPlugin(Godot godot) { super(godot); }
    @Override public String getPluginName() {return "ChildLocalAI";}
    @Override public Set<SignalInfo> getPluginSignals() {return new HashSet<>(Arrays.asList(
        new SignalInfo("status_result", Integer.class,String.class,String.class),
        new SignalInfo("reply_result", Integer.class,String.class,String.class)));}
    private void emit(int serial,boolean status,String value,String error) {
        if(status) emitSignal("status_result",serial,value,error);
        else emitSignal("reply_result",serial,error.isEmpty()?value:"",error);
    }
    private File modelFile() {
        Activity a=getActivity();
        if(a==null) throw new IllegalStateException();
        // noBackupFilesDir avoids copying user-provided weights into Android backups.
        try { return new File((File)Activity.class.getMethod("getNoBackupFilesDir").invoke(a),"child-local-model.gguf"); }
        catch(ReflectiveOperationException ignored) { throw new IllegalStateException(); }
    }
    private String availability() {
        if(!NATIVE_LOADED) return "native_unavailable";
        Activity a=getActivity();
        if(a==null) return "inactive";
        File f=modelFile();
        if(!f.isFile()||f.length()<MIN_MODEL_BYTES||f.length()>MAX_MODEL_BYTES) return "model_missing";
        ActivityManager manager=(ActivityManager)a.getSystemService(Context.ACTIVITY_SERVICE);
        if(manager==null) return "memory_unknown";
        ActivityManager.MemoryInfo memory=new ActivityManager.MemoryInfo();
        manager.getMemoryInfo(memory);
        if(memory.lowMemory || memory.availMem<2*f.length()+MEMORY_RESERVE) return "not_enough_memory";
        // API 29+: avoid starting inference when Android reports severe thermal throttling.
        try {
            Object power=a.getSystemService(Context.POWER_SERVICE);
            Object state=power.getClass().getMethod("getCurrentThermalStatus").invoke(power);
            if(state instanceof Integer && ((Integer)state)>=3) return "device_too_hot";
        } catch(ReflectiveOperationException ignored) {}
        return "";
    }
    @UsedByGodot public synchronized void check_status(int serial) {
        if(paused||destroyed) {emit(serial,true,"unavailable","inactive");return;}
        if(active!=null||pickerSerial!=null){emit(serial,true,"error","busy");return;}
        Operation op=new Operation(serial,NEXT_TICKET.incrementAndGet(),true,false);
        active=op;
        op.work=executor.submit(()->{
            try {
                String error=availability();
                if(error.isEmpty()&&!nativeProbe(modelFile().getAbsolutePath())) error="model_incompatible";
                finish(op,error.isEmpty()?"available":"unavailable",error);
            } catch(RuntimeException|LinkageError ignored){finish(op,"error","local_model_error");}
        });
    }
    @UsedByGodot public synchronized void request(int serial,String system,String history_json,String user) {
        if(paused||destroyed){emit(serial,false,"","inactive");return;}
        if(active!=null||pickerSerial!=null){emit(serial,false,"","busy");return;}
        final byte[][][] messages;
        try { messages=messages(system,history_json,user); }
        catch(Exception ignored){emit(serial,false,"","invalid_input");return;}
        Operation op=new Operation(serial,NEXT_TICKET.incrementAndGet(),false,false);
        active=op;
        op.work=executor.submit(()->generate(op,messages));
        op.deadline=watchdog.schedule(()->timeout(op),50,TimeUnit.SECONDS);
    }
    @UsedByGodot public synchronized void cancel(int serial) {
        if(active!=null&&active.serial==serial){Operation op=active;active=null;op.stop();}
        if(pickerSerial!=null&&pickerSerial==serial) pickerSerial=null;
    }
    /** Scene/proximity suspension: stop generation; no model remains resident after JNI returns. */
    @UsedByGodot public synchronized void release() {
        if(active!=null&&!active.importing){Operation op=active;active=null;op.stop();}
    }
    private synchronized void timeout(Operation op) {
        if(active!=op) return;
        active=null; op.stop(); emit(op.serial,false,"","timeout");
    }
    private synchronized void finish(Operation op,String value,String error) {
        if(active!=op) return;
        active=null;
        if(op.deadline!=null) op.deadline.cancel(false);
        if(op.cancelled||destroyed||(!op.importing&&paused)) return;
        emit(op.serial,op.status,value,error);
    }
    private void generate(Operation op,byte[][][] messages) {
        try {
            String status=availability();
            if(!status.isEmpty()){finish(op,"",status);return;}
            if(op.cancelled) return;
            if(!nativeProbe(modelFile().getAbsolutePath())){finish(op,"","model_incompatible");return;}
            if(op.cancelled) return;
            byte[] output=nativeGenerate(op.ticket,modelFile().getAbsolutePath(),messages[0],messages[1]);
            if(output==null || output.length==0){finish(op,"","local_model_error");return;}
            String reply=new String(output,StandardCharsets.UTF_8).trim();
            if(reply.isEmpty()||reply.length()>MAX_REPLY||reply.indexOf('\uFFFD')>=0){finish(op,"","invalid_response");return;}
            finish(op,reply,"");
        } catch(RuntimeException|LinkageError ignored){finish(op,"","local_model_error");}
    }
    @Override public synchronized void onMainPause() {
        paused=true;
        if(active!=null&&!active.importing){Operation op=active;active=null;op.stop();}
    }
    @Override public synchronized void onMainResume() {paused=false;}
    @Override public synchronized void onMainDestroy() {
        destroyed=true;
        if(active!=null){Operation op=active;active=null;op.stop();}
        pickerSerial=null;executor.shutdownNow();watchdog.shutdownNow();
    }

    /** Explicitly user-initiated Android document picker. No model download or broad storage permission. */
    @UsedByGodot public synchronized void import_model(int serial) {
        if(paused||destroyed||getActivity()==null){emit(serial,true,"unavailable","inactive");return;}
        if(!NATIVE_LOADED){emit(serial,true,"unavailable","native_unavailable");return;}
        if(active!=null||pickerSerial!=null){emit(serial,true,"error","busy");return;}
        pickerSerial=serial;
        Activity a=getActivity();
        a.runOnUiThread(()->{
            try {
                Intent picker=new Intent("android.intent.action.OPEN_DOCUMENT");
                picker.addCategory(Intent.CATEGORY_OPENABLE);
                picker.setType("*/*");
                a.startActivityForResult(picker,PICK_REQUEST);
            } catch(RuntimeException ignored){synchronized(this){if(pickerSerial!=null&&pickerSerial==serial){
                pickerSerial=null;emit(serial,true,"error","picker_unavailable");
            }}}
        });
    }
    @Override public synchronized void onMainActivityResult(int requestCode,int resultCode,Intent data) {
        if(requestCode!=PICK_REQUEST||pickerSerial==null) return;
        int serial=pickerSerial; pickerSerial=null;
        if(resultCode!=Activity.RESULT_OK||data==null||data.getData()==null){
            emit(serial,true,"unavailable","import_cancelled");return;
        }
        Operation op=new Operation(serial,NEXT_TICKET.incrementAndGet(),true,true); active=op;
        Uri uri=data.getData();
        op.work=executor.submit(()->copyModel(op,uri));
    }
    private void copyModel(Operation op,Uri uri) {
        File temp=null;
        try {
            File target=modelFile();
            temp=new File(target.getParentFile(),"child-local-model-import-"+op.ticket+".tmp");
            long room=target.getParentFile().getUsableSpace();
            if(room<MIN_MODEL_BYTES+MEMORY_RESERVE){finish(op,"unavailable","storage_low");return;}
            long total=0;
            try(InputStream in=getActivity().getContentResolver().openInputStream(uri);
                FileOutputStream out=new FileOutputStream(temp)) {
                if(in==null) throw new IOException();
                byte[] bytes=new byte[1024*1024];
                int read;
                byte[] header=new byte[4];
                int headerLen=0;
                while((read=in.read(bytes))!=-1){
                    if(op.cancelled) return;
                    total+=read;
                    if(total>MAX_MODEL_BYTES||total>room-MEMORY_RESERVE) throw new IOException();
                    int copy=Math.min(4-headerLen,read);
                    if(copy>0){System.arraycopy(bytes,0,header,headerLen,copy);headerLen+=copy;}
                    if(headerLen==4&&(header[0]!='G'||header[1]!='G'||header[2]!='U'||header[3]!='F')) throw new IOException();
                    out.write(bytes,0,read);
                }
                out.getFD().sync();
            }
            if(op.cancelled||total<MIN_MODEL_BYTES||!nativeProbe(temp.getAbsolutePath())||!temp.renameTo(target)) throw new IOException();
            String error=availability();
            finish(op,error.isEmpty()?"available":"unavailable",error.isEmpty()?"model_imported":error);
        } catch(IOException|RuntimeException|LinkageError ignored){finish(op,"error","model_import_failed");}
        finally{if(temp!=null&&temp.exists())temp.delete();}
    }
    private static String bounded(String text,int max){
        if(text==null||text.trim().isEmpty()||text.length()>max)throw new IllegalArgumentException();
        return text.trim();
    }
    static byte[][][] messages(String system,String history,String user) throws org.json.JSONException {
        String persona=bounded(system,2500),latest=bounded(user,600);
        if(history==null||history.length()>6200)throw new IllegalArgumentException();
        JSONArray entries=new JSONArray(history);
        if(entries.length()>8||entries.length()%2!=0)throw new IllegalArgumentException();
        List<byte[]> roles=new ArrayList<>(), contents=new ArrayList<>();
        roles.add(utf8("system"));contents.add(utf8(persona));
        int total=persona.length()+latest.length();
        for(int i=0;i<entries.length();i++){
            JSONObject entry=entries.getJSONObject(i);
            String role=i%2==0?"user":"assistant";
            if(entry.length()!=2||!role.equals(entry.getString("role"))||!(entry.get("content") instanceof String))throw new IllegalArgumentException();
            String line=bounded(entry.getString("content"),600); total+=line.length();
            roles.add(utf8(role));contents.add(utf8(line));
        }
        if(total>6500)throw new IllegalArgumentException();
        roles.add(utf8("user"));contents.add(utf8(latest));
        return new byte[][][]{roles.toArray(new byte[0][]),contents.toArray(new byte[0][])};
    }
    private static byte[] utf8(String text){
        if(text.indexOf('\u0000')>=0)throw new IllegalArgumentException();
        return text.getBytes(StandardCharsets.UTF_8);
    }
}
