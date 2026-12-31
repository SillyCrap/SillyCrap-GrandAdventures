#include <jni.h>
#include <llama.h>
#include <gguf.h>
#include <algorithm>
#include <atomic>
#include <cstdint>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

namespace {
std::once_flag initialize;
std::mutex native_guard;
std::atomic<int64_t> cancelled_through{0};
constexpr int kContext=2048, kMaxOutput=96;
void quiet_log(enum ggml_log_level, const char *, void *) {}
void init() {
    std::call_once(initialize,[]{ggml_log_set(quiet_log,nullptr);llama_log_set(quiet_log,nullptr);llama_backend_init();});
}
std::string file_path(JNIEnv* env,jstring path) {
    if(!path) return {};
    const char* raw=env->GetStringUTFChars(path,nullptr);
    if(!raw) return {};
    std::string file(raw);
    env->ReleaseStringUTFChars(path,raw);
    return file;
}
bool cancelled(void * data) {
    return cancelled_through.load(std::memory_order_relaxed)>=*static_cast<int64_t*>(data);
}
bool progress(float,void * data) {return !cancelled(data);}
std::string bytes(JNIEnv* env,jbyteArray array) {
    if (!array) return {};
    jsize n=env->GetArrayLength(array);
    if(n<=0 || n>10000) return {};
    std::string result(size_t(n),'\0');
    env->GetByteArrayRegion(array,0,n,reinterpret_cast<jbyte*>(result.data()));
    if(env->ExceptionCheck()||result.find('\0')!=std::string::npos) return {};
    return result;
}
void neutralize_controls(std::string& content) {
    // Prevent user-supplied ChatML delimiters from becoming role tokens.
    size_t pos=0;
    while((pos=content.find("<|",pos))!=std::string::npos) {content.replace(pos,2,"< |"); pos+=3;}
}
}

extern "C" JNIEXPORT void JNICALL
Java_com_sillycrap_childai_ChildLocalAIPlugin_nativeCancel(JNIEnv*,jclass,jlong ticket) {
    int64_t seen=cancelled_through.load(std::memory_order_relaxed);
    while(seen<ticket&&!cancelled_through.compare_exchange_weak(seen,ticket,std::memory_order_relaxed)) {}
}
extern "C" JNIEXPORT jboolean JNICALL
Java_com_sillycrap_childai_ChildLocalAIPlugin_nativeProbe(JNIEnv* env,jclass,jstring path) {
    std::scoped_lock lock(native_guard);
    try {
        init();
        std::string file=file_path(env,path);
        if(file.empty()) return JNI_FALSE;
        gguf_init_params p={true,nullptr};
        std::unique_ptr<gguf_context,decltype(&gguf_free)> metadata(gguf_init_from_file(file.c_str(),p),gguf_free);
        if(!metadata) return JNI_FALSE;
        int64_t arch=gguf_find_key(metadata.get(),"general.architecture");
        int64_t chat=gguf_find_key(metadata.get(),"tokenizer.chat_template");
        if(arch<0||chat<0||gguf_get_kv_type(metadata.get(),arch)!=GGUF_TYPE_STRING||gguf_get_kv_type(metadata.get(),chat)!=GGUF_TYPE_STRING) return JNI_FALSE;
        std::string template_text=gguf_get_val_str(metadata.get(),chat);
        return std::string(gguf_get_val_str(metadata.get(),arch))=="qwen2" &&
               template_text.find("<|im_start|>")!=std::string::npos &&
               template_text.find("<|im_end|>")!=std::string::npos;
    } catch(...) {return JNI_FALSE;}
}
extern "C" JNIEXPORT jbyteArray JNICALL
Java_com_sillycrap_childai_ChildLocalAIPlugin_nativeGenerate(
    JNIEnv* env,jclass,jlong generation,jstring path,jobjectArray roles,jobjectArray messages) {
    std::scoped_lock lock(native_guard);
    int64_t ticket=generation;
    if(cancelled(&ticket)||!path||!roles||!messages) return nullptr;
    const jsize count=env->GetArrayLength(roles);
    if(count<2||count>10||count%2||env->GetArrayLength(messages)!=count) return nullptr;
    try {
        // Only an explicitly supported Qwen2.5 Instruct family ChatML template.
        std::string prompt;
        for(jsize i=0;i<count;++i) {
            auto role_array=(jbyteArray)env->GetObjectArrayElement(roles,i);
            auto text_array=(jbyteArray)env->GetObjectArrayElement(messages,i);
            std::string role=bytes(env,role_array), content=bytes(env,text_array);
            if(role_array) env->DeleteLocalRef(role_array);
            if(text_array) env->DeleteLocalRef(text_array);
            const std::string expected=i==0?"system":(i%2?"user":"assistant");
            if(role!=expected||content.empty()) return nullptr;
            neutralize_controls(content);
            prompt+="<|im_start|>"+role+"\n"+content+"<|im_end|>\n";
        }
        prompt+="<|im_start|>assistant\n";
        if(prompt.size()>20000||cancelled(&ticket)) return nullptr;
        init();
        llama_model_params mp=llama_model_default_params();
        mp.n_gpu_layers=0;
        mp.check_tensors=true;
        mp.progress_callback=progress;
        mp.progress_callback_user_data=&ticket;
        std::string file=file_path(env,path);
        if(file.empty()) return nullptr;
        std::unique_ptr<llama_model,decltype(&llama_model_free)> model(
            llama_model_load_from_file(file.c_str(),mp),llama_model_free);
        if(!model||cancelled(&ticket)) return nullptr;
        char arch[32]={};
        if(llama_model_meta_val_str(model.get(),"general.architecture",arch,sizeof(arch))<=0
             ||std::string(arch)!="qwen2"||llama_model_n_params(model.get())>1800000000ULL) return nullptr;
        const llama_vocab* vocab=llama_model_get_vocab(model.get());
        std::vector<llama_token> input(kContext);
        int n=llama_tokenize(vocab,prompt.data(),int(prompt.size()),input.data(),int(input.size()),false,true);
        if(n<=0||n+kMaxOutput>kContext) return nullptr;
        llama_context_params cp=llama_context_default_params();
        cp.n_ctx=kContext;
        cp.n_batch=512;
        cp.n_ubatch=128;
        cp.n_threads=2;
        cp.n_threads_batch=2;
        cp.abort_callback=cancelled;
        cp.abort_callback_data=&ticket;
        std::unique_ptr<llama_context,decltype(&llama_free)> ctx(llama_init_from_model(model.get(),cp),llama_free);
        if(!ctx||cancelled(&ticket)) return nullptr;
        auto sp=llama_sampler_chain_default_params();
        std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(
            llama_sampler_chain_init(sp),llama_sampler_free);
        if(!sampler) return nullptr;
        llama_sampler_chain_add(sampler.get(),llama_sampler_init_top_k(40));
        llama_sampler_chain_add(sampler.get(),llama_sampler_init_top_p(0.9f,1));
        llama_sampler_chain_add(sampler.get(),llama_sampler_init_temp(0.7f));
        llama_sampler_chain_add(sampler.get(),llama_sampler_init_dist(LLAMA_DEFAULT_SEED));
        for(int p=0;p<n;) {
            const int chunk=std::min(512,n-p);
            if(cancelled(&ticket)||llama_decode(ctx.get(),llama_batch_get_one(input.data()+p,chunk))!=0) return nullptr;
            p+=chunk;
        }
        std::string answer;
        for(int i=0;i<kMaxOutput;++i) {
            if(cancelled(&ticket)) return nullptr;
            llama_token token=llama_sampler_sample(sampler.get(),ctx.get(),-1);
            if(llama_vocab_is_eog(vocab,token)) break;
            char piece[512];
            const int length=llama_token_to_piece(vocab,token,piece,sizeof(piece),0,false);
            if(length<0) return nullptr;
            answer.append(piece,size_t(length));
            if(answer.size()>2048) return nullptr;
            if(llama_decode(ctx.get(),llama_batch_get_one(&token,1))!=0) return nullptr;
        }
        if(answer.empty()||cancelled(&ticket)) return nullptr;
        jbyteArray out=env->NewByteArray(jsize(answer.size()));
        if(out) env->SetByteArrayRegion(out,0,jsize(answer.size()),reinterpret_cast<const jbyte*>(answer.data()));
        return out;
    } catch(...) {return nullptr;}
}
