#include "fsr3_history_state.h"
#include <cassert>
#include <cstdio>
#include <limits>

using namespace RendererRD;
static int passed = 0;
static void check(bool ok,const char *reason) {
	if (!ok) { std::fprintf(stderr,"FAIL %s\n",reason);std::abort(); }
	++passed;std::printf("PASS %s\n",reason);
}
static FSR3HistoryState::Frame frame(uint64_t n) {
	FSR3HistoryState::Frame f{};
	f.draw_frame=n;f.content_generation=1;
	f.input_width=832;f.input_height=520;f.output_width=1280;f.output_height=800;
	f.origin={0,0,0};f.forward={0,0,1};f.up={0,1,0};
	f.projection={1,0,0,0,0,1,0,0,0,0,1,-1,0,0,.1,0};
	return f;
}
int main() {
	auto t=fsr3_frame_step(1.0/60.0);
	check(std::abs(t.milliseconds-16.666667f)<0.001f&&!t.discontinuity,"60 FPS seconds become SDK ms");
	t=fsr3_frame_step(1.0/40);
	check(t.milliseconds==25.f&&!t.discontinuity,"Deck 40 Hz time conversion");
	t=fsr3_frame_step(1.0/30);
	check(std::abs(t.milliseconds-33.333333f)<0.001f&&!t.discontinuity,"30 FPS time conversion");
	t=fsr3_frame_step(.2);
	check(t.milliseconds==100.f&&t.discontinuity,"long pause clamps and requests reset");
	t=fsr3_frame_step(0.0);
	check(t.milliseconds>1.f&&t.discontinuity,"zero step safe reset");
	t=fsr3_frame_step(-.016);
	check(t.milliseconds>1.f&&t.discontinuity,"negative step safe reset");
	t=fsr3_frame_step(std::numeric_limits<double>::quiet_NaN());
	check(t.discontinuity&&std::isfinite(t.milliseconds),"NaN step safe reset");
	t=fsr3_frame_step(.0001);
	check(t.milliseconds==1.f&&t.discontinuity,"sub-ms step guard");
	FSR3HistoryState p1,p2;auto a=frame(1);
	check(p1.needs_reset(a,false),"first viewport first frame resets");
	p1.finish(a,true);auto b=frame(2);
	check(!p1.needs_reset(b,false),"stable successive frames keep history");
	check(p2.needs_reset(b,false),"second viewport starts independently");
	p2.finish(b,true);
	p1.finish(b,true);auto c=frame(3);c.origin={.1,0,0};
	check(!p1.needs_reset(c,false),"smooth camera translation no reset");
	c.origin={8,0,0};check(p1.needs_reset(c,false),"camera teleport resets");
	c=frame(3);c.forward={1,0,0};check(p1.needs_reset(c,false),"camera yaw cut resets");
	c=frame(3);c.up={1,0,0};check(p1.needs_reset(c,false),"camera roll cut resets");
	c=frame(3);c.projection[0]=1.03;check(!p1.needs_reset(c,false),"small continuous zoom keeps history");
	c.projection[0]=1.5;check(p1.needs_reset(c,false),"large projection cut resets");
	c=frame(3);c.orthographic=true;check(p1.needs_reset(c,false),"projection type change resets");
	c=frame(3);c.input_width=960;check(p1.needs_reset(c,false),"render size change resets");
	c=frame(3);c.output_width=1920;check(p1.needs_reset(c,false),"output size change resets");
	c=frame(3);c.content_generation=2;check(p1.needs_reset(c,false),"explicit model/scene generation change resets");
	check(!p2.needs_reset(frame(3),false),"other viewport history unaffected by model swap");
	check(p1.needs_reset(frame(8),false),"skipped viewport frames reset");
	check(p1.needs_reset(frame(2),false),"duplicate/stale render frame resets");
	check(p1.needs_reset(frame(3),true),"elapsed time discontinuity resets");
	c=frame(3);c.forward={0,0,0};check(p1.needs_reset(c,false),"degenerate camera rejected");
	c=frame(3);c.projection[0]=std::numeric_limits<double>::infinity();check(p1.needs_reset(c,false),"invalid projection resets");
	c=frame(3);c.input_width=0;check(p1.needs_reset(c,false),"invalid render size resets");
	p1.finish(frame(3),false);check(p1.needs_reset(frame(4),false),"failed dispatch invalidates history");
	check(!p2.needs_reset(frame(3),false),"failed P1 dispatch does not disturb P2");
	p1.finish(frame(4),true);check(!p1.needs_reset(frame(5),false),"successful recovery resumes normal accumulation");
	p1.invalidate();check(p1.needs_reset(frame(5),false),"direct reset invalidates current context");
	std::printf("PURE FSR3 HISTORY/FRAME CONTRACT %d passed. NO GPU TEST.\n",passed);
}
