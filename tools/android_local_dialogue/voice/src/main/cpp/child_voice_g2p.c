/* GPL-3.0-or-later when linked with eSpeak-ng. Separate optional G2P component. */
#include <jni.h>
#include <espeak-ng/speak_lib.h>
#include <string.h>
#include <stdlib.h>

JNIEXPORT jboolean JNICALL Java_com_sillycrap_childvoice_NativeG2P_initialize(JNIEnv *env,jclass cls,jstring path) {
    (void)cls;
    const char *data=(*env)->GetStringUTFChars(env,path,0);
    if(!data) return JNI_FALSE;
    int rate=espeak_Initialize(AUDIO_OUTPUT_SYNCHRONOUS,0,data,espeakINITIALIZE_DONT_EXIT);
    (*env)->ReleaseStringUTFChars(env,path,data);
    if(rate<=0) return JNI_FALSE;
    return espeak_SetVoiceByName("en-us")==EE_OK?JNI_TRUE:JNI_FALSE;
}
JNIEXPORT jstring JNICALL Java_com_sillycrap_childvoice_NativeG2P_phonemize(JNIEnv *env,jclass cls,jstring input) {
    (void)cls;
    const char *text=(*env)->GetStringUTFChars(env,input,0);
    if(!text) return 0;
    const void *p=text;
    char output[8192]={0};
    size_t used=0;
    while(p) {
        const char *ipa=espeak_TextToPhonemes(&p,1,0x02);
        if(!ipa) break;
        size_t n=strlen(ipa);
        if(n>sizeof(output)-used-2){used=0;break;}
        if(used && n) output[used++]=' ';
        memcpy(output+used,ipa,n);
        used+=n;
        output[used]=0;
    }
    (*env)->ReleaseStringUTFChars(env,input,text);
    return used?(*env)->NewStringUTF(env,output):0;
}
JNIEXPORT void JNICALL Java_com_sillycrap_childvoice_NativeG2P_shutdown(JNIEnv *env,jclass cls) {
    (void)env;(void)cls; espeak_Terminate();
}
