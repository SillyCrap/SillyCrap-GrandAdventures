package com.sillycrap.childvoice;
/** Caller ownership for the one shared ONNX + global native phonemizer engine.
 * Invoked under ChildLocalVoicePlugin's synchronized monitor. */
final class VoiceLane {
    static final int NONE=0,CHILD=1,NARRATOR=2;
    private int owner=NONE,serial=-1;
    int owner(){return owner;}
    boolean available(int wanted){return valid(wanted)&&(owner==NONE||owner==wanted);}
    private static boolean valid(int wanted){return wanted==CHILD||wanted==NARRATOR;}
    boolean claim(int wanted){if(!available(wanted))return false;owner=wanted;return true;}
    boolean begin(int wanted,int request){if(owner!=wanted||serial!=-1||request<0)return false;serial=request;return true;}
    boolean finish(int wanted,int request){if(owner!=wanted||serial!=request||request<0)return false;serial=-1;return true;}
    boolean cancel(int wanted,int request){if(owner!=wanted||serial<0||(request>=0&&request!=serial))return false;serial=-1;return true;}
    boolean release(int wanted){if(owner!=wanted)return false;clear();return true;}
    void clear(){owner=NONE;serial=-1;}
}
