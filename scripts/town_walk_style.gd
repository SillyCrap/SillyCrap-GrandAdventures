extends RefCounted
## Cadence multiplier, weight-shift angle, lift as a fraction of height,
## and phase offset. Only used during grounded walk, never for one-off acts.
## Keep the offsets close to the authored step, with room for different
## silhouettes (heavy yak, quick rats, broad bird waddle).
const STYLES := {
	"alf": Vector4(1.27, 0.025, 0.008, 0.00),
	"badger": Vector4(1.13, 0.025, 0.009, 0.00),
	"bear": Vector4(1.12, 0.047, 0.014, 0.00),
	"belton": Vector4(1.10, 0.031, 0.008, 0.00),
	"carl": Vector4(1.19, 0.026, 0.011, 0.05),
	"casey": Vector4(1.14, 0.022, 0.007, 0.07),
	"cat_frantic": Vector4(1.08, 0.018, 0.010, 0.00),
	"cat_honey": Vector4(1.08, 0.018, 0.010, 0.00),
	"cheeks": Vector4(1.28, 0.048, 0.012, 0.00),
	"chick": Vector4(1.18, 0.030, 0.022, 0.00),
	"gomez": Vector4(1.14, 0.027, 0.007, 0.00),
	"jui_herder": Vector4(1.11, 0.028, 0.009, 0.00),
	"medusa": Vector4(1.00, 0.014, 0.000, 0.00),
	"ralph": Vector4(1.13, 0.025, 0.020, 0.00),
	"ram": Vector4(1.16, 0.024, 0.006, 0.00),
	"rat": Vector4(1.14, 0.021, 0.011, 0.00),
	"ratkid": Vector4(1.12, 0.022, 0.019, 0.00),
	"stiffles": Vector4(1.20, 0.032, 0.008, 0.11),
	"walter": Vector4(1.13, 0.063, 0.011, 0.00),
	"yak": Vector4(1.17, 0.031, 0.009, 0.00),
}
