package com.sillycrap.childvoice;

import ai.onnxruntime.*;
import java.io.*;
import java.nio.*;
import java.util.*;
import java.util.regex.*;

/** Persistent local approved Kokoro engine. All work belongs on a single background thread. */
public final class LocalVoiceEngine implements AutoCloseable {
    static final int RATE=24000, MAX_S=25, STYLE_ROWS=510, STYLE_WIDTH=256;
    private final OrtEnvironment env;
    private final OrtSession session;
    private final float[] bella, michael, fenrir;
    private static final Map<Integer,Integer> VOCAB = new HashMap<>();
    static {
        VOCAB.put(59, 1);
        VOCAB.put(58, 2);
        VOCAB.put(44, 3);
        VOCAB.put(46, 4);
        VOCAB.put(33, 5);
        VOCAB.put(63, 6);
        VOCAB.put(8212, 9);
        VOCAB.put(8230, 10);
        VOCAB.put(34, 11);
        VOCAB.put(40, 12);
        VOCAB.put(41, 13);
        VOCAB.put(8220, 14);
        VOCAB.put(8221, 15);
        VOCAB.put(32, 16);
        VOCAB.put(771, 17);
        VOCAB.put(675, 18);
        VOCAB.put(677, 19);
        VOCAB.put(678, 20);
        VOCAB.put(680, 21);
        VOCAB.put(7517, 22);
        VOCAB.put(43879, 23);
        VOCAB.put(65, 24);
        VOCAB.put(73, 25);
        VOCAB.put(79, 31);
        VOCAB.put(81, 33);
        VOCAB.put(83, 35);
        VOCAB.put(84, 36);
        VOCAB.put(87, 39);
        VOCAB.put(89, 41);
        VOCAB.put(7498, 42);
        VOCAB.put(97, 43);
        VOCAB.put(98, 44);
        VOCAB.put(99, 45);
        VOCAB.put(100, 46);
        VOCAB.put(101, 47);
        VOCAB.put(102, 48);
        VOCAB.put(104, 50);
        VOCAB.put(105, 51);
        VOCAB.put(106, 52);
        VOCAB.put(107, 53);
        VOCAB.put(108, 54);
        VOCAB.put(109, 55);
        VOCAB.put(110, 56);
        VOCAB.put(111, 57);
        VOCAB.put(112, 58);
        VOCAB.put(113, 59);
        VOCAB.put(114, 60);
        VOCAB.put(115, 61);
        VOCAB.put(116, 62);
        VOCAB.put(117, 63);
        VOCAB.put(118, 64);
        VOCAB.put(119, 65);
        VOCAB.put(120, 66);
        VOCAB.put(121, 67);
        VOCAB.put(122, 68);
        VOCAB.put(593, 69);
        VOCAB.put(592, 70);
        VOCAB.put(594, 71);
        VOCAB.put(230, 72);
        VOCAB.put(946, 75);
        VOCAB.put(596, 76);
        VOCAB.put(597, 77);
        VOCAB.put(231, 78);
        VOCAB.put(598, 80);
        VOCAB.put(240, 81);
        VOCAB.put(676, 82);
        VOCAB.put(601, 83);
        VOCAB.put(602, 85);
        VOCAB.put(603, 86);
        VOCAB.put(604, 87);
        VOCAB.put(607, 90);
        VOCAB.put(609, 92);
        VOCAB.put(613, 99);
        VOCAB.put(616, 101);
        VOCAB.put(618, 102);
        VOCAB.put(669, 103);
        VOCAB.put(623, 110);
        VOCAB.put(624, 111);
        VOCAB.put(331, 112);
        VOCAB.put(627, 113);
        VOCAB.put(626, 114);
        VOCAB.put(628, 115);
        VOCAB.put(248, 116);
        VOCAB.put(632, 118);
        VOCAB.put(952, 119);
        VOCAB.put(339, 120);
        VOCAB.put(633, 123);
        VOCAB.put(638, 125);
        VOCAB.put(635, 126);
        VOCAB.put(641, 128);
        VOCAB.put(637, 129);
        VOCAB.put(642, 130);
        VOCAB.put(643, 131);
        VOCAB.put(648, 132);
        VOCAB.put(679, 133);
        VOCAB.put(650, 135);
        VOCAB.put(651, 136);
        VOCAB.put(652, 138);
        VOCAB.put(611, 139);
        VOCAB.put(612, 140);
        VOCAB.put(967, 142);
        VOCAB.put(654, 143);
        VOCAB.put(658, 147);
        VOCAB.put(660, 148);
        VOCAB.put(712, 156);
        VOCAB.put(716, 157);
        VOCAB.put(720, 158);
        VOCAB.put(688, 162);
        VOCAB.put(690, 164);
        VOCAB.put(8595, 169);
        VOCAB.put(8594, 171);
        VOCAB.put(8599, 172);
        VOCAB.put(8600, 173);
        VOCAB.put(7547, 177);
    }
    private static final Pattern TOKEN=Pattern.compile("[\\p{L}]+(?:['’][\\p{L}]+)*|[0-9]+|[.,!?;:—…()\"“”]|[\\s-]+");
    public LocalVoiceEngine(File pack) throws Exception {
        File model=new File(pack,"model.onnx");
        if (!model.isFile() || model.length()<1000000L || model.length()>400000000L) throw new IOException("model unavailable");
        bella=readVoice(new File(pack,"af_bella.f32"));
        michael=readVoice(new File(pack,"am_michael.f32"));
        fenrir=VoicePack.narratorVerified(pack)?readVoice(new File(pack,VoicePack.NARRATOR_FILE)):null;
        File data=new File(pack,"espeak-ng-data");
        if(!new File(data,"en_dict").isFile() || !new File(data,"phondata").isFile())
            throw new IOException("phonemizer unavailable");
        if(!NativeG2P.initialize(pack.getAbsolutePath())) throw new IOException("phonemizer failed");
        env=OrtEnvironment.getEnvironment();
        env.setTelemetry(false); // No runtime telemetry from the local dialogue experiment.
        try(OrtSession.SessionOptions options=new OrtSession.SessionOptions()) {
            options.setIntraOpNumThreads(2);
            options.setInterOpNumThreads(1);
            // CPU EP only. Current official runtime, not the historical ARM64 build.
            session=env.createSession(model.getAbsolutePath(),options);
        }
        if(!session.getInputNames().equals(new HashSet<>(Arrays.asList("tokens","style","speed")))) {
            session.close();
            throw new IOException("unexpected model");
        }
    }
    private static float[] readVoice(File file) throws IOException {
        int size=STYLE_ROWS*STYLE_WIDTH;
        if(!file.isFile() || file.length()!=size*4L) throw new IOException("voice unavailable");
        byte[] bytes=new byte[size*4];
        try(DataInputStream in=new DataInputStream(new FileInputStream(file))) {in.readFully(bytes);}
        float[] vals=new float[size];
        ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN).asFloatBuffer().get(vals);
        for(float v:vals) if(!Float.isFinite(v)) throw new IOException("invalid style");
        return vals;
    }
    public long[] tokens(String text) {
        if(text==null || text.length()>280 || text.trim().isEmpty()) throw new IllegalArgumentException("invalid reply");
        ArrayList<Long> out=new ArrayList<>();
        Matcher m=TOKEN.matcher(text);
        int pos=0, words=0;
        while(m.find()) {
            if(m.start()!=pos) throw new IllegalArgumentException("unsupported word or symbol");
            pos=m.end(); String part=m.group();
            if(Character.isLetterOrDigit(part.codePointAt(0))) {
                String ipa=NativeG2P.phonemize(part);
                if(ipa==null || ipa.trim().isEmpty()) throw new IllegalArgumentException("unknown pronunciation");
                int count=0;
                for(int i=0;i<ipa.length();) {
                    int c=ipa.codePointAt(i);i+=Character.charCount(c);
                    if(c==0x0361 || c==0x035c || c=='_') continue;
                    Integer id=VOCAB.get(c);
                    if(id==null) throw new IllegalArgumentException("unsupported phoneme");
                    out.add((long)id);if(Character.isLetter(c))count++;
                }
                if(count==0) throw new IllegalArgumentException("empty pronunciation");
                words++;
            } else if(part.trim().isEmpty() || part.matches("[\\s-]+")) {
                if(!out.isEmpty() && out.get(out.size()-1)!=16L) out.add(16L);
            } else {
                String[] marks={";",":",",",".","!","?","—","…","\"","(",")","“","”"};
                int[] ids={1,2,3,4,5,6,9,10,11,12,13,14,15};
                for(int i=0;i<marks.length;i++) if(part.equals(marks[i])) out.add((long)ids[i]);
            }
        }
        if(pos!=text.length() || words==0 || out.size()>510) throw new IllegalArgumentException("unspeakable reply");
        while(!out.isEmpty() && out.get(out.size()-1)==16L) out.remove(out.size()-1);
        long[] ids=new long[out.size()+2];
        for(int i=0;i<out.size();i++) ids[i+1]=out.get(i);
        return ids;
    }
    public boolean narratorReady(){return fenrir!=null;}
    public byte[] generate(String form,String text) throws Exception {
        boolean narrator="narrator".equals(form);
        if(!"daughter".equals(form) && !"son".equals(form) && !(narrator&&narratorReady())) throw new IllegalArgumentException("invalid/unavailable form");
        long[] ids=tokens(narrator?NarratorDsp.pronounce(text):text);
        float[] voice=narrator?fenrir:form.equals("daughter")?bella:michael;
        float[][] style={Arrays.copyOfRange(voice,(ids.length-3)*STYLE_WIDTH,(ids.length-2)*STYLE_WIDTH)};
        float[] speed={narrator?.88f:form.equals("daughter")?1.03f:1f};
        try(OnnxTensor t=OnnxTensor.createTensor(env,new long[][]{ids});
            OnnxTensor v=OnnxTensor.createTensor(env,style);
            OnnxTensor s=OnnxTensor.createTensor(env,speed)) {
            Map<String,OnnxTensor> input=new HashMap<>();
            input.put("tokens",t); input.put("style",v); input.put("speed",s);
            try(OrtSession.Result res=session.run(input)) {
                float[] audio=(float[])res.get(0).getValue();
                if(audio.length<100 || audio.length>RATE*MAX_S) throw new IOException("invalid duration");
                for(float f:audio) if(!Float.isFinite(f)) throw new IOException("invalid audio");
                if(form.equals("daughter")) audio=approvedPitch(audio);
                if(narrator) audio=NarratorDsp.process(audio);
                return wav(audio);
            }
        }
    }
    // 1.05 pitch through resampling, then 0.98 tempo via waveform-similarity overlap-add.
    // Retains the approved pitch without requiring FFmpeg or another native library.
    public static float[] approvedPitch(float[] raw) {
        int n=(int)(raw.length/1.05);
        float[] pitched=new float[n];
        for(int i=0;i<n;i++) {
            double x=i*1.05; int k=(int)x; float t=(float)(x-k);
            pitched[i]=raw[k]*(1-t)+raw[Math.min(k+1,raw.length-1)]*t;
        }
        int target=(int)(n/.98);
        float[] output=new float[target];
        int frame=720, hop=360, search=96;
        if(n<frame*2) return pitched;
        System.arraycopy(pitched,0,output,0,Math.min(frame,target));
        for(int dst=hop;dst<target;dst+=hop) {
            int center=(int)(dst*.98);
            int best=Math.min(center,n-1); double bestScore=-2;
            int overlap=Math.min(hop, target-dst);
            for(int candidate=Math.max(0,center-search);candidate<=Math.min(n-frame,center+search);candidate+=4) {
                double dot=0, a=1e-9,b=1e-9;
                for(int j=0;j<overlap;j+=4) {
                    double x=output[dst+j], y=pitched[candidate+j];
                    dot+=x*y; a+=x*x; b+=y*y;
                }
                double score=dot/Math.sqrt(a*b) - Math.abs(candidate-center)*0.000001;
                if(score>bestScore){bestScore=score;best=candidate;}
            }
            for(int j=0;j<Math.min(frame,target-dst);j++) {
                float y=pitched[Math.min(best+j,n-1)];
                float mix=j<hop?(float)j/hop:1f;
                output[dst+j]=output[dst+j]*(1-mix)+y*mix;
            }
        }
        return output;
    }
    public static byte[] wav(float[] audio) throws IOException {
        if(audio.length<100 || audio.length>RATE*MAX_S) throw new IOException("invalid waveform");
        ByteBuffer out=ByteBuffer.allocate(44+audio.length*2).order(ByteOrder.LITTLE_ENDIAN);
        out.put(new byte[]{'R','I','F','F'}).putInt(36+audio.length*2).put(new byte[]{'W','A','V','E','f','m','t',' '});
        out.putInt(16).putShort((short)1).putShort((short)1).putInt(RATE).putInt(RATE*2).putShort((short)2).putShort((short)16);
        out.put(new byte[]{'d','a','t','a'}).putInt(audio.length*2);
        for(float x:audio) out.putShort((short)(Math.max(-.98f,Math.min(.98f,x))*32767));
        return out.array();
    }
    @Override public void close() throws OrtException {session.close();NativeG2P.shutdown();}
}
