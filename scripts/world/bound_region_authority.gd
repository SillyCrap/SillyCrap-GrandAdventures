extends RefCounted
## Two intentionally separate authorities: immutable compiled package,
## or explicit actual source-native review context. The latter never
## claims a package, native host certificate or release authority.
const PACKAGE="res://scripts/world/verified_world_stream_package.gd"
const REVIEW="res://scripts/world/native_bound_owner_review.gd"
static func compiled(ctx)->bool:
 return OS.has_feature("template") and ctx is RefCounted and ctx.get_script()!=null and ctx.get_script().resource_path==PACKAGE and ctx.claims_bound_split()
static func review(ctx)->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and "--qa-native-typed-owner-review" in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args() and ctx is RefCounted and ctx.get_script()!=null and ctx.get_script().resource_path==REVIEW and ctx.review_allowed()
static func accepts(ctx)->bool:return compiled(ctx) or review(ctx)
