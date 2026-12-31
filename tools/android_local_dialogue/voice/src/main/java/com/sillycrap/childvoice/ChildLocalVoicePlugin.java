package com.sillycrap.childvoice;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.io.*;
import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import java.util.*;
import java.util.concurrent.*;

/** Optional installed model only. This plugin has no network or download path. */
public final class ChildLocalVoicePlugin extends GodotPlugin {
    private final ThreadPoolExecutor executor=new ThreadPoolExecutor(1,1,0L,TimeUnit.MILLISECONDS,new LinkedBlockingQueue<>());
    private String state="unavailable";
    private volatile LocalVoiceEngine engine;
    private boolean started=false, paused=false, destroyed=false;
    private long generation=0,warmGeneration=0;
    private static final int PICK_REQUEST=0x4356;
    private Integer pickerSerial;
    private boolean importing=false;
    private Future<?> pending;
    public ChildLocalVoicePlugin(Godot godot){super(godot);}
    @Override public String getPluginName(){return "ChildLocalVoice";}
    @Override public Set<SignalInfo> getPluginSignals(){
        return new HashSet<>(Arrays.asList(new SignalInfo("completed",Integer.class,byte[].class,String.class),new SignalInfo("import_result",Integer.class,String.class,String.class)));
    }
    @UsedByGodot public synchronized String check_status(){
        if(destroyed || paused) return "unavailable";
        if(importing || pickerSerial!=null) return "unavailable";
        if(started) return state;
        File pack=packFile();
        if(pack==null || !VoicePack.present(pack))return "unavailable";
        started=true;
        state="starting";
        final long lease=++warmGeneration;
        executor.execute(()->{
            LocalVoiceEngine created=null;
            try {
                created=new LocalVoiceEngine(pack);
                synchronized(this){
                    if(!destroyed&&lease==warmGeneration){engine=created;created=null;state="ready";}
                }
            } catch(Exception | LinkageError ignored) {
                synchronized(this){if(lease==warmGeneration)state="unavailable";}
                try{NativeG2P.shutdown();}catch(LinkageError ignored2){}
            } finally {
                if(created!=null) try{created.close();}catch(Exception ignored){}
            }
        });
        return state;
    }
    @UsedByGodot public synchronized boolean request(int serial,String form,String text){
        if(!check_status().equals("ready") || pending!=null || text==null || text.length()>280 ||
          !("daughter".equals(form) || "son".equals(form))) return false;
        final long lease=++generation;
        pending=executor.submit(()-> {
            byte[] wav=new byte[0];
            String problem="";
            try {wav=engine.generate(form,text);} catch(Exception | LinkageError ignored) {
                problem="Unable to synthesize this reply locally.";
            }
            synchronized(this){
                if(lease!=generation || paused || destroyed) return;
                pending=null;
                emitSignal("completed",serial,wav,problem);
            }
        });
        return true;
    }
    @UsedByGodot public synchronized void cancel(){
        generation++;
        if(pending!=null){pending.cancel(false);pending=null;executor.purge();}
    }
    @UsedByGodot public synchronized void release(){
        cancel();
        warmGeneration++;
        started=false;state="unavailable";
        if(!destroyed)executor.execute(()->{
            LocalVoiceEngine old=engine;engine=null;
            if(old!=null)try{old.close();}catch(Exception ignored){}
        });
    }
    private File packFile(){
        if(getActivity()==null)return null;
        try{
            Object dir=getActivity().getClass().getMethod("getNoBackupFilesDir").invoke(getActivity());
            return dir instanceof File?new File((File)dir,"child_voice"):null;
        }catch(Exception ignored){return null;}
    }
    @UsedByGodot public synchronized void import_voice_pack(int serial){
        if(destroyed||paused||getActivity()==null||importing||pickerSerial!=null){
            emitSignal("import_result",serial,"unavailable","inactive_or_busy");return;
        }
        release();
        pickerSerial=serial;
        Activity activity=getActivity();
        activity.runOnUiThread(()->{
            try{
                Intent picker=new Intent("android.intent.action.OPEN_DOCUMENT");
                picker.addCategory(Intent.CATEGORY_OPENABLE);
                picker.setType("application/zip");
                activity.startActivityForResult(picker,PICK_REQUEST);
            }catch(RuntimeException ignored){synchronized(this){
                if(pickerSerial!=null&&pickerSerial==serial){pickerSerial=null;emitSignal("import_result",serial,"unavailable","picker_unavailable");}
            }}
        });
    }
    @Override public synchronized void onMainActivityResult(int requestCode,int resultCode,Intent data){
        if(requestCode!=PICK_REQUEST||pickerSerial==null)return;
        int serial=pickerSerial;pickerSerial=null;
        if(resultCode!=Activity.RESULT_OK||data==null||data.getData()==null){
            emitSignal("import_result",serial,"unavailable","import_cancelled");return;
        }
        final Uri uri=data.getData();
        final Activity activity=getActivity();
        final File target=packFile();
        importing=true;
        executor.execute(()->{
            String problem="voice_pack_import_failed";
            File temp=null,backup=null;
            try{
                if(target==null||activity==null)throw new IOException();
                File dir=target.getParentFile();
                if(dir.getUsableSpace()<VoicePack.size()+96L*1024*1024)throw new IOException("storage low");
                temp=new File(dir,"child_voice_import_"+System.nanoTime());
                try(InputStream in=activity.getContentResolver().openInputStream(uri)){
                    if(in==null)throw new IOException();
                    VoicePack.unpack(in,temp);
                }
                synchronized(this){
                    if(destroyed)throw new IOException("inactive");
                    backup=new File(dir,"child_voice_previous_"+System.nanoTime());
                    if(target.exists()&&!target.renameTo(backup))throw new IOException();
                    if(!temp.renameTo(target)){
                        if(backup.exists())backup.renameTo(target);
                        throw new IOException();
                    }
                    problem="";
                }
            }catch(Exception ignored){}
            finally{
                if(temp!=null&&temp.exists())VoicePack.remove(temp);
                if(backup!=null&&backup.exists()&&target.exists())VoicePack.remove(backup);
                synchronized(this){
                    importing=false;started=false;state="unavailable";
                    if(!destroyed)emitSignal("import_result",serial,problem.isEmpty()?"imported":"unavailable",problem);
                }
            }
        });
    }
    @Override public synchronized void onMainPause(){paused=true;release();}
    @Override public synchronized void onMainResume(){paused=false;}
    @Override public synchronized void onMainDestroy(){
        release();destroyed=true;pickerSerial=null;
        executor.shutdown();
    }
}
