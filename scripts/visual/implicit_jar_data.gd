extends RefCounted
# Exact source array and native packed bytes. Axes are transposed z,y,x for Godot.
const CHUNKS = {
	"base_0": {
		"width": 28,
		"height": 784,
		"format": "RH",
		"bytes": 43904,
		"sha256": "7a78a7794d4487e687249c4a84e7b96f43eb8c9a48446285db21501f661c2f13"
	},
	"residual_0": {
		"width": 112,
		"height": 1792,
		"format": "R8",
		"bytes": 200704,
		"sha256": "20b248e51984acf505bdbc01f8c9b25ded192adddbcc78ff414a9b583e74c099"
	},
	"residual_1": {
		"width": 112,
		"height": 1792,
		"format": "R8",
		"bytes": 200704,
		"sha256": "b605e726099ebbcc864744da85c03f5ae5502d941d672c9abe2503cc985ebf8f"
	},
	"residual_2": {
		"width": 112,
		"height": 1792,
		"format": "R8",
		"bytes": 200704,
		"sha256": "e44474187a1aafe91b842d0dd3a0050aa896c2a404398a938df4b8d2737959ca"
	},
	"residual_3": {
		"width": 112,
		"height": 1792,
		"format": "R8",
		"bytes": 200704,
		"sha256": "bbd78269cd908b555b96763aacde1e3e7dcafb7ad8e336e939474a1310412066"
	},
	"residual_4": {
		"width": 112,
		"height": 1792,
		"format": "R8",
		"bytes": 200704,
		"sha256": "1bcb03a8d8faced4f68d6745e381cd21722b56467a37ac71a65a5625dca4ba3b"
	},
	"residual_5": {
		"width": 112,
		"height": 1792,
		"format": "R8",
		"bytes": 200704,
		"sha256": "4eaa9c05fd83e730719bfecf6ab6143e742b201475b190d9995a4adb7a50b36f"
	},
	"residual_6": {
		"width": 112,
		"height": 1792,
		"format": "R8",
		"bytes": 200704,
		"sha256": "908c6415e548c194a6d5fc4c7e28960aa73abb6e1fa1c7592913c8a028df76ce"
	},
	"photo_0": {
		"width": 384,
		"height": 128,
		"format": "RGBA8",
		"bytes": 196608,
		"sha256": "6b0827942856da048c1cceacde9f0305f877222de47ca1adaf8301be02059307"
	},
	"photo_1": {
		"width": 384,
		"height": 128,
		"format": "RGBA8",
		"bytes": 196608,
		"sha256": "c0e09bb3a9855ed8427b491496e60a5437ac5c5cdd29f8c9f612d04390ba4dc7"
	},
	"photo_2": {
		"width": 384,
		"height": 128,
		"format": "RGBA8",
		"bytes": 196608,
		"sha256": "d381b7a51a19299adcb350d250d754d042f6071e0732f66b6df5da1a205991cf"
	},
	"fallback_0": {
		"width": 1,
		"height": 384,
		"format": "RGBF",
		"bytes": 4608,
		"sha256": "bd89758af0c8606e4a031f135b8c251701e75f51b3d830be1a8c9df8c8bc5cac"
	}
}
const TENSORS = {
	"base": {
		"sha256": "7a78a7794d4487e687249c4a84e7b96f43eb8c9a48446285db21501f661c2f13",
		"bytes": 43904,
		"chunks": [
			"base_0"
		]
	},
	"residual": {
		"sha256": "6374867810bb41c83f32d3cc64776f2ae47d3ee6c9a483607caec5c245d44a95",
		"bytes": 1404928,
		"chunks": [
			"residual_0",
			"residual_1",
			"residual_2",
			"residual_3",
			"residual_4",
			"residual_5",
			"residual_6"
		]
	},
	"photo": {
		"sha256": "7012c5ba04e926a0cee85ec476b9a3497094001ec84d71223e1f9ae0b6efba0e",
		"bytes": 589824,
		"chunks": [
			"photo_0",
			"photo_1",
			"photo_2"
		]
	},
	"fallback": {
		"sha256": "bd89758af0c8606e4a031f135b8c251701e75f51b3d830be1a8c9df8c8bc5cac",
		"bytes": 4608,
		"chunks": [
			"fallback_0"
		]
	}
}
const RESIDUAL_SCALE = 0.0004044179804623127
const LO=Vector3(-1.059999942779541,-1.059999942779541,-1.059999942779541)
const HI=Vector3(1.059999942779541,1.059999942779541,1.059999942779541)
