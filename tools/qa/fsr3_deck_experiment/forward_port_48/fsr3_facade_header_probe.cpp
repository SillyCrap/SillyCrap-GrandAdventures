// Compile-only proof stock FSR2 and FSR3 facade headers can coexist.
#include "servers/rendering/renderer_rd/effects/fsr2.h"
#include "fsr3_adapter.h"
namespace RendererRD {
bool fsr3_facade_header_probe(FSR2Effect *p_stock_effect, FSR3Adapter *p_new_effect, const FSR3Adapter::Parameters &p) {
    return p_stock_effect && p_new_effect && p_new_effect->upscale(p);
}
}
