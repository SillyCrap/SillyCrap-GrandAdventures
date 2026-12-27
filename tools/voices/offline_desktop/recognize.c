/* Original bounded offline bridge for CMU PocketSphinx 5.0.4.
 * Reads one explicitly captured raw 16kHz mono PCM utterance on stdin.
 * Prints only a recognized phrase (never raw audio). No file/network I/O
 * except reading bundled model/dict/grammar. No microphone device opened. */
#include <pocketsphinx.h>
#include <pocketsphinx/logmath.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
static int fail(const char *why){printf("ERROR|%s\n",why);return 1;}
static int complete_phrase(const char *hyp){
    if(!hyp)return 0;
    const char *phrases[]={"hello","good morning","good evening","hi dad","hi there","how are you","how is it going","are you okay","who are you","what is your name","what should i call you","who is your dad","who is your father","where is your dad","tell me a joke","can you tell me a joke","say something funny","i need help","can you help me","help me","i am lost","where are we going","where should i go","what do i do","what now","where is the map","where is stiffles","where is larry","do you like stiffles","who is your favorite","i like stiffles","i like larry","i love stiffles","i love larry","can you hear me","are you listening","can you see me","are you real","are we in a game","what do you think","thank you","thanks","goodbye","see you later","bye","stop listening","stop talking","why","why is that","what do you mean","tell me more","and then","what else","can you explain","what about your dad","what about your brother","what about your sister","i am sad","i am tired","i am happy","you are funny","that was funny","hello how are you","hi how are you","hey tell me a joke","what about larry","do you have a brother","do you have a sister",NULL};
    char copy[256];
    snprintf(copy,sizeof copy,"%s",hyp);
    size_t n=strlen(copy);
    if(n>7 && strcmp(copy+n-7," please")==0)copy[n-7]=0;
    for(int i=0;phrases[i];i++){
        if(strcmp(copy,phrases[i])==0)return 1;
        const char *p=copy;
        if(strncmp(p,"hey ",4)==0)p+=4;
        else if(strncmp(p,"hi ",3)==0)p+=3;
        else if(strncmp(p,"okay ",5)==0)p+=5;
        if(strcmp(p,phrases[i])==0)return 1;
    }
    return 0;
}
int main(int argc,char **argv){
    if(argc!=3)return fail("Invalid local recognition input");
    long n=strtol(argv[2],NULL,10);
    if(n<8000 || n>192000 || n%2)return fail("Invalid speech length");
    unsigned char *bytes=malloc((size_t)n);
    int16_t *pcm=malloc((size_t)n);
    if(!bytes||!pcm)return fail("Local speech memory unavailable");
    if(fread(bytes,1,(size_t)n,stdin)!=(size_t)n)return fail("Incomplete speech input");
    double energy=0.;
    for(long i=0;i<n/2;i++){
        pcm[i]=(int16_t)((uint16_t)bytes[2*i]|((uint16_t)bytes[2*i+1]<<8));
        double x=pcm[i]/32768.;energy+=x*x;
    }
    memset(bytes,0,(size_t)n);free(bytes);
    if(sqrt(energy/(n/2))<.008){memset(pcm,0,(size_t)n);free(pcm);puts("OK|");return 0;}
    /* VAD provides pre-roll and a quiet tail. Remove long low-energy
       padding before recognition, retaining a little context. */
    long first=-1,last=-1;
    for(long i=0;i<n/2;i+=160){
        long end=i+160<n/2?i+160:n/2;
        double e=0.;
        for(long j=i;j<end;j++){double x=pcm[j]/32768.;e+=x*x;}
        if(sqrt(e/(end-i))>.009){if(first<0)first=i;last=end;}
    }
    if(first<0){memset(pcm,0,(size_t)n);free(pcm);puts("OK|");return 0;}
    first=first>320?first-320:0;
    last=last+640<n/2?last+640:n/2;
    char hmm[4096],dict[4096],grammar[4096];
    if(snprintf(hmm,sizeof hmm,"%s/model",argv[1])>=sizeof hmm ||
       snprintf(dict,sizeof dict,"%s/utterances.dict",argv[1])>=sizeof dict ||
       snprintf(grammar,sizeof grammar,"%s/utterances.jsgf",argv[1])>=sizeof grammar)return fail("Invalid local model path");
    ps_config_t *config=ps_config_init(NULL);
    ps_config_set_str(config,"hmm",hmm);
    ps_config_set_str(config,"dict",dict);
    ps_config_set_str(config,"jsgf",grammar);
    ps_config_set_str(config,"lm",NULL);
    ps_config_set_str(config,"loglevel","ERROR");
    ps_config_set_float(config,"samprate",16000);
    ps_decoder_t *dec=ps_init(config);
    ps_config_free(config);
    if(!dec){memset(pcm,0,(size_t)n);free(pcm);return fail("Offline acoustic model unavailable");}
    int rc=ps_start_utt(dec);
    if(rc==0)rc=ps_process_raw(dec,pcm+first,(size_t)(last-first),0,1);
    memset(pcm,0,(size_t)n);free(pcm);
    if(rc>=0)rc=ps_end_utt(dec);
    if(rc<0){ps_free(dec);return fail("Offline recognition failed");}
    int32 score=0;
    const char *hyp=ps_get_hyp(dec,&score);
    double confidence=logmath_exp(ps_get_logmath(dec),ps_get_prob(dec));
    /* A grammar limits interpretation to supported phrases; do not
       treat arbitrary noise as a command. */
    if(hyp && *hyp && complete_phrase(hyp) && confidence>=0.06 && (double)score/(ps_get_n_frames(dec)>0?ps_get_n_frames(dec):1)>=-35.0)printf("OK|%.240s\n",hyp);
    else puts("OK|");
    ps_free(dec);return 0;
}
