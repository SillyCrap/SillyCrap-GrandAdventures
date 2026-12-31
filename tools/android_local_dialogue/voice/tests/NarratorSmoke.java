package com.sillycrap.childvoice;
import java.io.*;
import java.nio.*;
import java.nio.file.*;
import java.util.*;
import java.util.zip.*;
public class NarratorSmoke {
    static int checks;
    static void require(boolean b,String what){if(!b)throw new AssertionError(what);System.out.println("PASS "+what);checks++;}
    static void wave(byte[] b,String form){require(b.length>2000&&ByteBuffer.wrap(b).order(ByteOrder.LITTLE_ENDIAN).getInt(24)==24000,form+" WAV PCM24k");}
    static void pack(File pack, boolean narrator) throws Exception {
        File target=Files.createTempDirectory("narpack").toFile();target.delete();
        PipedInputStream in=new PipedInputStream(128*1024);PipedOutputStream out=new PipedOutputStream(in);
        Thread sender=new Thread(()->{try(ZipOutputStream zip=new ZipOutputStream(out)){
            zip.setLevel(0);byte[] data=new byte[65536];ArrayList<String> names=new ArrayList<>(VoicePack.SIZES.keySet());if(narrator)names.add(VoicePack.NARRATOR_FILE);
            for(String n:names){zip.putNextEntry(new ZipEntry(n));try(InputStream f=new FileInputStream(new File(pack,n))){int len;while((len=f.read(data))!=-1)zip.write(data,0,len);}zip.closeEntry();}
        }catch(Exception e){throw new RuntimeException(e);}});sender.start();
        try{VoicePack.unpack(in,target);require(VoicePack.present(target)&&VoicePack.narratorVerified(target)==narrator,(narrator?"v2":"legacy")+" streamed pack exact hash verified");}
        finally{in.close();sender.join();VoicePack.remove(target);}
    }
    public static void main(String[] args) throws Exception {
        VoiceLane l=new VoiceLane();require(l.claim(VoiceLane.NARRATOR)&&l.begin(VoiceLane.NARRATOR,73),"narrator acquires isolated request");
        require(!l.claim(VoiceLane.CHILD)&&!l.cancel(VoiceLane.CHILD,-1)&&!l.release(VoiceLane.CHILD),"child cannot cancel narrator");
        require(!l.cancel(VoiceLane.NARRATOR,74)&&!l.finish(VoiceLane.NARRATOR,74),"stale serial rejected");
        require(l.cancel(VoiceLane.NARRATOR,73)&&!l.finish(VoiceLane.NARRATOR,73)&&l.begin(VoiceLane.NARRATOR,75),"cancelled callback ignored and replacement admitted");
        require(l.finish(VoiceLane.NARRATOR,75)&&l.release(VoiceLane.NARRATOR)&&l.claim(VoiceLane.CHILD)&&l.begin(VoiceLane.CHILD,7),"child resumes after narrator release");
        require(!l.release(VoiceLane.NARRATOR)&&l.finish(VoiceLane.CHILD,7),"narrator cannot cancel child");
        l.clear();require(l.owner()==VoiceLane.NONE,"lifecycle clear");
        float[] sine=new float[24000];for(int i=0;i<sine.length;i++)sine[i]=(float)(.25*Math.sin(2*Math.PI*200*i/24000));
        float[] y=NarratorDsp.pitchTempo(sine);int crossing=0;for(int i=2001;i<y.length-1000;i++)if(y[i]>=0&&y[i-1]<0)crossing++;
        double pitch=crossing*24000./(y.length-3001);System.out.println("Pitch "+pitch+" Hz, samples "+y.length);
        require(Math.abs(pitch-180)<4&&Math.abs(y.length-24000/.9/1.08)<4,"pitch .90 and tempo 1.08");
        float[] impulse=new float[2000];impulse[3]=.5f;float[] echo=NarratorDsp.echo(impulse);
        require(Math.abs(echo[3]-.2)<1e-6&&Math.abs(echo[963]-.03)<1e-6,"40ms echo impulse equals FFmpeg gains");
        File pack=new File(args[0]);String text="I suppose you found another clue. Keep your eyes open, Larry.";
        try(LocalVoiceEngine e=new LocalVoiceEngine(pack)){
            require(e.narratorReady(),"exact am_fenrir style available");
            byte[] narrator=e.generate("narrator",text);wave(narrator,"narrator");Files.write(Path.of(args[2]),narrator);
            float[] a=new float[(narrator.length-44)/2];ByteBuffer b=ByteBuffer.wrap(narrator).order(ByteOrder.LITTLE_ENDIAN);b.position(44);double peak=0;for(int i=0;i<a.length;i++){a[i]=b.getShort()/32767f;peak=Math.max(peak,Math.abs(a[i]));}
            double loud=NarratorDsp.loudness(a);System.out.println("Narrator integrated loudness "+loud+", sample peak "+peak);
            require(loud>-22&&loud<-13&&peak<=Math.pow(10,-1.5/20),"narrator loudness and peak bounded");
            wave(e.generate("daughter","Larry, Stiffles! A snorflebug zigzagged into Wonderland."),"daughter");wave(e.generate("son","Hey, where did the honey go?"),"son");
        }
        try(LocalVoiceEngine old=new LocalVoiceEngine(new File(args[1]))){
            require(!old.narratorReady(),"legacy pack child voice ready but narrator unavailable");
            try{old.generate("narrator",text);throw new AssertionError("missing voice fallback");}catch(IllegalArgumentException expected){require(true,"no substitution on missing narrator style");}
            wave(old.generate("son","Hey, where did the honey go?"),"legacy son");
        }
        pack(pack,true);pack(new File(args[1]),false);
        System.out.println("TOTAL "+checks+" checks");
    }
}
