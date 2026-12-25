// CPU-only ABI test against official AMD public headers. All function bodies
// below are explicit MOCKS, no DLL, hardware provider, native dispatch or pixels.
#ifndef _WIN32
#define __declspec(x)
#endif
#include "provider_contract.hpp"
#include <cassert>
#include <cstdio>
#include <memory>
#include <unordered_set>

using namespace silly::fsr_experiment;
struct MockContext {
    const ffxApiHeader *create_chain = nullptr;
    uint64_t provider = 0;
    int records = 0;
    bool reset = false;
    uint64_t required = FFX_API_QUERY_RESOURCE_INPUT_COLOR | FFX_API_QUERY_RESOURCE_INPUT_DEPTH |
                        FFX_API_QUERY_RESOURCE_INPUT_MV;
};
static constexpr uint64_t mock4=0x40042, mock3=0x31064;
static constexpr uint64_t backend_tag=0x01000001; // dummy header, not a Vulkan device
static bool wrong_context=false, reject_resource_query=false, require_reactive=false, reject_next_frame=false,
            bad_count=false, unknown_requirement=false;
static int create_count=0, destroy_count=0, dispatch_count=0;
static std::unordered_set<MockContext *> live;
static std::string provider_name(uint64_t id) {
    return id==mock4 ? "Mock FSR 4.1.2" : "Mock FSR 3.1.6";
}
static MockContext *ctx(ffxContext *p) { return p ? static_cast<MockContext *>(*p) : nullptr; }

static ffxReturnCode_t query(ffxContext *context,ffxQueryDescHeader *header) {
    if (header->type == FFX_API_QUERY_DESC_TYPE_GET_VERSIONS) {
        auto &q=*reinterpret_cast<ffxQueryDescGetVersions*>(header);
        assert(!context && q.createDescType==FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE && q.device);
        if (!q.versionIds && !q.versionNames) {*q.outputCount=bad_count ? 1000 : 2;return FFX_API_RETURN_OK;}
        assert(*q.outputCount>=2);*q.outputCount=2;
        q.versionIds[0]=mock3; q.versionIds[1]=mock4; // newest NOT first, deliberately.
        q.versionNames[0]="Mock FSR 3.1.6";q.versionNames[1]="Mock FSR 4.1.2";return FFX_API_RETURN_OK;
    }
    auto *c=ctx(context);assert(c && live.count(c));
    if(header->type==FFX_API_QUERY_DESC_TYPE_GET_PROVIDER_VERSION) {
        auto &q=*reinterpret_cast<ffxQueryGetProviderVersion *>(header);
        q.versionId=c->provider;q.versionName=c->provider==mock4?"Mock FSR 4.1.2":"Mock FSR 3.1.6";return FFX_API_RETURN_OK;
    }
    if(header->type==FFX_API_QUERY_DESC_TYPE_UPSCALE_GET_RESOURCE_REQUIREMENTS) {
        if(reject_resource_query)return FFX_API_RETURN_PROVIDER_NO_SUPPORT_NEW_DESCTYPE;
        auto &q=*reinterpret_cast<ffxQueryDescUpscaleGetResourceRequirements *>(header);
        q.required_resources=c->required|(unknown_requirement ? uint64_t(1)<<44 : 0);
        if(require_reactive)q.required_resources|=FFX_API_QUERY_RESOURCE_INPUT_REACTIVEMASK;
        q.optional_resources=FFX_API_QUERY_RESOURCE_INPUT_TRANSPARENCYCOMPOSITION;
        return FFX_API_RETURN_OK;
    }
    return FFX_API_RETURN_ERROR_UNKNOWN_DESCTYPE;
}
static ffxReturnCode_t create(ffxContext *context,ffxCreateContextDescHeader *h,const ffxAllocationCallbacks*) {
    assert(context && !*context && h->type==FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE);
    auto *version = reinterpret_cast<const ffxCreateContextDescUpscaleVersion *>(h->pNext);
    assert(version && version->header.type==FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE_VERSION &&
           version->version==FFX_UPSCALER_VERSION);
    auto *override = reinterpret_cast<const ffxOverrideVersion *>(version->header.pNext);
    assert(override && override->header.type==FFX_API_DESC_TYPE_OVERRIDE_VERSION && override->header.pNext &&
           override->header.pNext->type==backend_tag);
    auto *c=new MockContext;
    c->provider=wrong_context ? mock3 : override->versionId;
    c->create_chain=h;live.insert(c);++create_count;*context=c;return FFX_API_RETURN_OK;
}
static ffxReturnCode_t destroy(ffxContext *context,const ffxAllocationCallbacks*) {
    auto *c=ctx(context); assert(c && live.erase(c)==1); delete c;*context=nullptr;++destroy_count;return FFX_API_RETURN_OK;
}
static ffxReturnCode_t dispatch(ffxContext *context,const ffxDispatchDescHeader *header) {
    auto *c=ctx(context);assert(c && live.count(c));
    // Check creation descriptors retained at stable memory long after create returned.
    auto *version=reinterpret_cast<const ffxCreateContextDescUpscaleVersion *>(c->create_chain->pNext);
    auto *override=reinterpret_cast<const ffxOverrideVersion *>(version->header.pNext);
    assert(version->version==FFX_UPSCALER_VERSION && override->versionId==c->provider);
    assert(header->type==FFX_API_DISPATCH_DESC_TYPE_UPSCALE&&!header->pNext);
    auto *d=reinterpret_cast<const ffxDispatchDescUpscale *>(header);
    ++dispatch_count;c->reset=d->reset;
    if(reject_next_frame){reject_next_frame=false;return FFX_API_RETURN_ERROR_RUNTIME_ERROR;}
    ++c->records;return FFX_API_RETURN_OK;
}
static uint64_t dummy[64]={};
static FfxApiResource resource(int id,uint32_t w,uint32_t h,uint32_t format,bool output=false){
    FfxApiResource r{};
    r.resource=&dummy[id]; r.description.type=FFX_API_RESOURCE_TYPE_TEXTURE2D;
    r.description.width=w;r.description.height=h;r.description.depth=1;r.description.format=format;
    r.description.usage=output?FFX_API_RESOURCE_USAGE_UAV:FFX_API_RESOURCE_USAGE_READ_ONLY;
    r.state=output?FFX_API_RESOURCE_STATE_UNORDERED_ACCESS:FFX_API_RESOURCE_STATE_COMPUTE_READ;
    return r;
}
static ffxDispatchDescUpscale frame(unsigned rw=1280,unsigned rh=720,unsigned ow=1920,unsigned oh=1080){
    ffxDispatchDescUpscale f{};f.commandList=&dummy[0];
    f.color=resource(1,rw,rh,FFX_API_SURFACE_FORMAT_R16G16B16A16_FLOAT);
    f.depth=resource(2,rw,rh,FFX_API_SURFACE_FORMAT_R32_FLOAT);
    f.motionVectors=resource(3,rw,rh,FFX_API_SURFACE_FORMAT_R16G16_FLOAT);
    f.output=resource(4,ow,oh,FFX_API_SURFACE_FORMAT_R16G16B16A16_FLOAT,true);
    f.renderSize={rw,rh};f.upscaleSize={ow,oh};f.jitterOffset={.25f,-.25f};
    f.motionVectorScale={float(rw),float(rh)};f.frameTimeDelta=16.667f;
    f.preExposure=1.f;f.cameraNear=.05f;f.cameraFar=4000.f;f.cameraFovAngleVertical=1.2f;f.viewSpaceToMetersFactor=1.f;
    return f;
}
static int passed=0;
static void check(bool b,const char *desc){if(!b){std::fprintf(stderr,"FAIL %s\n",desc);std::abort();}++passed;std::printf("PASS %s\n",desc);}
int main(){
    const Api api{create,destroy,query,dispatch};const auto flags=FFX_UPSCALE_ENABLE_HIGH_DYNAMIC_RANGE|
        FFX_UPSCALE_ENABLE_DEPTH_INVERTED|FFX_UPSCALE_ENABLE_AUTO_EXPOSURE|FFX_UPSCALE_ENABLE_DYNAMIC_RESOLUTION;
    ffxApiHeader backend{backend_tag,nullptr};
    void *device=&dummy[60];Provider wanted{mock4,provider_name(mock4)};
    check(enumerate({},device).empty(),"missing exported functions fail closed");
    bad_count=true;check(enumerate(api,device).empty(),"unreasonable provider count fails closed");bad_count=false;
    auto versions=enumerate(api,device);
    check(versions.size()==2&&versions[0].id==mock3&&versions[1].id==mock4,"real ABI two-pass enumeration does not assume order");
    ViewportSession a(api),b(api);
    check(!a.create({mock4,"wrong name"},device,&backend,{1920,1080},{1920,1080},flags),"unlisted version rejected");
    wrong_context=true;
    check(!a.create(wanted,device,&backend,{1920,1080},{1920,1080},flags)&&!a.diagnostic().context_verified&&live.empty(),"mismatched context provider rejected/destroyed");
    wrong_context=false;reject_resource_query=true;
    check(!a.create(wanted,device,&backend,{1920,1080},{1920,1080},flags)&&live.empty(),"old or unknown requirement query fails closed");
    reject_resource_query=false;unknown_requirement=true;
    check(!a.create(wanted,device,&backend,{1920,1080},{1920,1080},flags)&&live.empty(),"unknown required resource fails closed");
    unknown_requirement=false;
    check(a.create(wanted,device,&backend,{1920,1080},{1920,1080},flags),"explicit override and matching queried context");
    check(a.diagnostic().context_provider_id==mock4&&a.diagnostic().context_provider_name==wanted.name&&!a.diagnostic().frame_recorded,"provider verified but no dispatch claimed yet");
    check(b.create(wanted,device,&backend,{960,540},{960,540},flags)&&live.size()==2,"second viewport uses independent context");
    check(a.dispatch(frame(),1),"first viewport records exact ABI dispatch");
    check(a.diagnostic().frame_recorded&&a.diagnostic().recorded_frame==1&&a.diagnostic().dispatch_recorded==1,"recorded proof is per-frame");
    check(!b.diagnostic().frame_recorded&&b.diagnostic().dispatch_recorded==0,"second viewport not falsely certified");
    check(b.dispatch(frame(640,360,960,540),1),"second viewport small resolution");
    auto find_context_recorded=[](int n,bool reset) {return std::count_if(live.begin(),live.end(),[&](auto*c){return c->records==n&&c->reset==reset;})>0;};
    check(find_context_recorded(1,true),"first-frame reset set");
    check(a.dispatch(frame(),2)&&find_context_recorded(2,false),"stable history does not reset every frame");
    a.mark_discontinuity();
    check(!a.diagnostic().frame_recorded&&b.diagnostic().frame_recorded,"camera cut isolates seat history");
    check(a.dispatch(frame(),3)&&find_context_recorded(3,true),"camera cut resets current context");
    check(a.dispatch(frame(1152,648),4)&&find_context_recorded(4,true),"dynamic render size resets history");
    auto invalid=frame();invalid.color.resource=invalid.output.resource;const int dcount=dispatch_count;
    check(!a.dispatch(invalid,5)&&dispatch_count==dcount&&a.diagnostic().fallback_required,"alias input/output rejected before SDK call");
    invalid=frame();invalid.motionVectors.description.width=1;
    check(!a.dispatch(invalid,6)&&!a.diagnostic().frame_recorded,"wrong render-resource size rejects");
    invalid=frame();invalid.output.description.usage=0;
    check(!a.dispatch(invalid,7),"missing UAV output usage rejected");
    invalid=frame();invalid.motionVectors.description.format=FFX_API_SURFACE_FORMAT_R8_UNORM;
    check(!a.dispatch(invalid,8),"wrong motion format rejected");
    invalid=frame();invalid.frameTimeDelta=0;
    check(!a.dispatch(invalid,9),"invalid frame time rejected");
    invalid=frame();invalid.frameTimeDelta=.01667f;
    check(!a.dispatch(invalid,9),"seconds accidentally passed instead of milliseconds rejected");
    reject_next_frame=true;
    check(!a.dispatch(frame(),10)&&a.diagnostic().last_code==FFX_API_RETURN_ERROR_RUNTIME_ERROR&&a.diagnostic().fallback_required&&!a.diagnostic().frame_recorded,"SDK dispatch failure cannot masquerade as FSR");
    check(a.dispatch(frame(),11)&&find_context_recorded(5,true),"recovery resets accumulation");
    const auto generation=a.diagnostic().generation;
    check(a.close_after_gpu_idle()&&live.size()==1&&!a.diagnostic().context_verified&&b.diagnostic().context_verified,"fence-safe close leaves other seat intact");
    check(a.create(wanted,device,&backend,{1280,720},{1280,720},flags)&&a.diagnostic().generation==generation+1&&!a.diagnostic().frame_recorded,"new context lifetime on output resize");
    check(a.dispatch(frame(800,450,1280,720),12),"recreated output size works");
    check(a.close_after_gpu_idle(),"close resized context");
    require_reactive=true;
    check(a.create(wanted,device,&backend,{1920,1080},{1920,1080},flags),"resource requirements per actual context");
    check(!a.dispatch(frame(),13),"missing required reactive mask fails closed");
    auto with_reactive=frame();with_reactive.reactive=resource(6,1280,720,FFX_API_SURFACE_FORMAT_R8_UNORM);
    check(a.dispatch(with_reactive,14),"actual required reactive mask accepted");
    check(a.close_after_gpu_idle(),"close reactive viewport");
    require_reactive=false;
    check(a.create(wanted,device,&backend,{1920,1080},{1920,1080},flags & ~FFX_UPSCALE_ENABLE_DYNAMIC_RESOLUTION),"static size context");
    check(a.dispatch(frame(),15)&&!a.dispatch(frame(1152,648),16)&&a.diagnostic().fallback_required,"static size context rejects dynamic resize");
    check(a.close_after_gpu_idle()&&b.close_after_gpu_idle()&&live.empty()&&create_count==destroy_count,"all mock contexts destroyed exactly");
    std::printf("CPU MOCK ABI CONTRACT %d passed; %d create, %d destroy, %d SDK dispatch calls. NO GPU OR DLL TEST.\n",passed,create_count,destroy_count,dispatch_count);
}
