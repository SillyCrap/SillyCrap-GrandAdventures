package com.sillycrap.childvoice;
final class NativeG2P {
    static {System.loadLibrary("childvoice_g2p");}
    static native boolean initialize(String dataParent);
    static native String phonemize(String word);
    static native void shutdown();
}
