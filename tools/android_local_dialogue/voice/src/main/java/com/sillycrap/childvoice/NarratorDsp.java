package com.sillycrap.childvoice;
import java.util.regex.Pattern;

/** Parameter-matched mobile adaptation of tools/voices/record.py's Narrator preset.
 * Not a bit-identical FFmpeg atempo/loudnorm implementation. Child DSP is untouched. */
final class NarratorDsp {
    private static final int RATE=24000;
    private static final double PITCH=.90, TEMPO=1.08, PEAK=Math.pow(10,-1.5/20.0);
    static String pronounce(String text) {
        if(text==null || text.length()>280)throw new IllegalArgumentException("invalid reply");
        String[][] map={{"Jui Jui","Jew Jew"},{"Ja-Wu","Jaw-Woo"},{"Bee-lantis","Bee-lantiss"},{"Rider and Waite","Rider and Wait"},{"Gomez's","Go-mez's"},{"Hmph","Humph"}};
        for(String[] row:map)text=Pattern.compile(Pattern.quote(row[0]),Pattern.CASE_INSENSITIVE).matcher(text).replaceAll(row[1]);
        return text;
    }
    static float[] pitchTempo(float[] raw) {
        int n=(int)(raw.length/PITCH);
        float[] pitched=new float[n];
        for(int i=0;i<n;i++) {
            double x=i*PITCH;int k=(int)x;double t=x-k;
            pitched[i]=(float)(raw[k]*(1-t)+raw[Math.min(k+1,raw.length-1)]*t);
        }
        int target=(int)(n/TEMPO);
        float[] output=new float[target];
        int frame=720,hop=360,search=144;
        if(n<frame*2){System.arraycopy(pitched,0,output,0,target);return output;}
        System.arraycopy(pitched,0,output,0,Math.min(frame,target));
        for(int dst=hop;dst<target;dst+=hop) {
            int center=Math.min((int)(dst*TEMPO),n-frame),best=center;
            int overlap=Math.min(hop,target-dst); double bestScore=-2;
            for(int candidate=Math.max(0,center-search);candidate<=Math.min(n-frame,center+search);candidate+=4) {
                double dot=0,a=1e-9,b=1e-9;
                for(int k=0;k<overlap;k+=4){double x=output[dst+k],y=pitched[candidate+k];dot+=x*y;a+=x*x;b+=y*y;}
                double score=dot/Math.sqrt(a*b)-Math.abs(candidate-center)*1e-6;
                if(score>bestScore){best= candidate;bestScore=score;}
            }
            for(int k=0;k<Math.min(frame,target-dst);k++){
                float y=pitched[Math.min(n-1,best+k)],mix=k<hop?(float)k/hop:1f;
                output[dst+k]=output[dst+k]*(1-mix)+y*mix;
            }
        }
        return output;
    }
    static float[] echo(float[] raw){
        int delay=RATE*40/1000;
        float[] out=new float[raw.length+delay];
        // FFmpeg aecho=0.8:0.5:40:0.12: measured impulse response.
        for(int i=0;i<raw.length;i++){out[i]+=raw[i]*.4f;out[i+delay]+=raw[i]*.06f;}
        return out;
    }
    // BS.1770 K-weighting filter design: bilinear form used for the standard shelf/RLB stages.
    private static double[] kFilter(boolean shelf){
        double f=shelf?1681.974450955533:38.13547087602444;
        double q=shelf?.7071752369554196:.5003270373238773;
        double k=Math.tan(Math.PI*f/RATE),den=1+k/q+k*k;
        if(!shelf)return new double[]{1,-2,1,2*(k*k-1)/den,(1-k/q+k*k)/den};
        double vh=Math.pow(10,3.999843853973347/20),vb=Math.pow(vh,.4996667741545416);
        return new double[]{(vh+vb*k/q+k*k)/den,2*(k*k-vh)/den,(vh-vb*k/q+k*k)/den,2*(k*k-1)/den,(1-k/q+k*k)/den};
    }
    private static double[] filter(double[] a,double[] c){
        double[] o=new double[a.length];double x1=0,x2=0,y1=0,y2=0;
        for(int i=0;i<a.length;i++){double x=a[i],y=c[0]*x+c[1]*x1+c[2]*x2-c[3]*y1-c[4]*y2;x2=x1;x1=x;y2=y1;y1=y;o[i]=y;}
        return o;
    }
    static double loudness(float[] input){
        double[] x=new double[input.length];for(int i=0;i<input.length;i++)x[i]=input[i];
        x=filter(filter(x,kFilter(true)),kFilter(false));
        int block=Math.min(RATE*4/10,x.length),hop=RATE/10;
        if(block==0)return -100;
        double[] blocks=new double[1+(x.length-block)/hop];int used=0;double total=0;
        for(int i=0;i<blocks.length;i++){double sum=0;for(int j=0;j<block;j++)sum+=x[i*hop+j]*x[i*hop+j];double e=sum/block;if(-.691+10*Math.log10(Math.max(e,1e-12))>=-70){blocks[used++]=e;total+=e;}}
        if(used==0)return -100;
        double gate=total/used*.1;int count=0;double accepted=0;
        for(int i=0;i<used;i++)if(blocks[i]>=gate){count++;accepted+=blocks[i];}
        return count==0?-100:-.691+10*Math.log10(accepted/count);
    }
    // Smooth gain limiting with 5ms lookahead and 45ms exponential release.
    // This reaches the preset loudness without clipping high transient peaks.
    private static float[] limit(float[] raw,double gain){
        int look=RATE/200;
        int[] queue=new int[raw.length];int head=0,tail=0,loaded=0;
        float[] out=new float[raw.length];double envelope=1,release=Math.exp(-1.0/(RATE*.045)),ceiling=PEAK/1.05;
        for(int i=0;i<raw.length;i++){
            while(loaded<Math.min(raw.length,i+look+1)){
                while(tail>head&&Math.abs(raw[queue[tail-1]])<=Math.abs(raw[loaded]))tail--;
                queue[tail++]=loaded++;
            }
            while(tail>head&&queue[head]<i)head++;
            double max=Math.max(1e-9,Math.abs(raw[queue[head]])*gain),wanted=Math.min(1,ceiling/max);
            envelope=wanted<envelope?wanted:Math.min(wanted,1-(1-envelope)*release);
            out[i]=(float)(raw[i]*gain*envelope);
        }
        return out;
    }
    static float[] process(float[] raw){
        float[] y=echo(pitchTempo(raw));
        double measured=loudness(y);
        if(measured<=-70)throw new IllegalArgumentException("silent narration");
        double gain=Math.pow(10,(-16-measured)/20);
        float[] out=limit(y,gain);
        // Bounded corrective passes towards -16 LUFS after transient control.
        for(int i=0;i<3;i++){
            double diff=-16-loudness(out);
            if(Math.abs(diff)<.35)break;
            gain*=Math.pow(10,Math.max(-3,Math.min(3,diff))/20);
            out=limit(y,gain);
        }
        return out;
    }
}
