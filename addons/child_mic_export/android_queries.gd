@tool
extends RefCounted
## Godot 4.8's supported prebuilt manifest hook uses Android binary XML.
## Append strings without remapping existing indices/resource IDs and add
## only the RecognitionService visibility query. Refuse unknown structures.
const SERVICE:="android.speech.RecognitionService"
const ANDROID_NS:="http://schemas.android.com/apk/res/android"
const NONE:=0xffffffff

static func _string_at(pool:PackedByteArray,offset:int,utf8:bool)->String:
	if offset<0 or offset>=pool.size():return ""
	if utf8:
		var c:=int(pool[offset]);offset+=1
		if c&128:offset+=1
		if offset>=pool.size():return ""
		var length:=int(pool[offset]);offset+=1
		if length&128:
			if offset>=pool.size():return ""
			length=((length&127)<<8)|int(pool[offset]);offset+=1
		if offset+length>pool.size():return ""
		return pool.slice(offset,offset+length).get_string_from_utf8()
	if offset+2>pool.size():return ""
	var length:=pool.decode_u16(offset);offset+=2
	if length&32768:
		if offset+2>pool.size():return ""
		length=((length&32767)<<16)|pool.decode_u16(offset);offset+=2
	if offset+length*2>pool.size():return ""
	return pool.slice(offset,offset+length*2).get_string_from_utf16()

static func _str_bytes(value:String,utf8:bool)->PackedByteArray:
	var data:=PackedByteArray()
	if utf8:
		var b:=value.to_utf8_buffer()
		if value.length()>=128 or b.size()>=128:return data
		data.append(value.length());data.append(b.size());data.append_array(b);data.append(0)
	else:
		var b:=value.to_utf16_buffer()
		if b.size()/2>=32768:return data
		data.resize(2);data.encode_u16(0,b.size()/2);data.append_array(b);data.append(0);data.append(0)
	return data

static func _start(name_idx:int,namespace_idx:=-1,attribute_idx:=-1,value_idx:=-1)->PackedByteArray:
	var attr:=attribute_idx>=0
	var size_:=56 if attr else 36
	var out:=PackedByteArray();out.resize(size_)
	out.encode_u16(0,0x102);out.encode_u16(2,16);out.encode_u32(4,size_)
	out.encode_u32(12,NONE);out.encode_u32(16,NONE);out.encode_u32(20,name_idx)
	out.encode_u16(24,20);out.encode_u16(26,20);out.encode_u16(28,1 if attr else 0)
	if attr:
		out.encode_u32(36,namespace_idx);out.encode_u32(40,attribute_idx);out.encode_u32(44,value_idx)
		out.encode_u16(48,8);out[50]=0;out[51]=3;out.encode_u32(52,value_idx)
	return out

static func _end(name_idx:int)->PackedByteArray:
	var out:=PackedByteArray();out.resize(24)
	out.encode_u16(0,0x103);out.encode_u16(2,16);out.encode_u32(4,24)
	out.encode_u32(12,NONE);out.encode_u32(16,NONE);out.encode_u32(20,name_idx)
	return out

static func _parse(data:PackedByteArray)->Dictionary:
	if data.size()<8 or data.decode_u16(0)!=3 or data.decode_u16(2)!=8 or data.decode_u32(4)!=data.size():return {}
	var at:=8;var strings:Array[String]=[]
	var pool_off:=-1;var pool_size:=0;var pool_header:=0;var pool_start:=0;var utf8:=false;var sorted_flag:=0
	var resource_map:=PackedByteArray()
	var stack:Array[String]=[]
	var insert_at:=-1;var queries_end:=-1;var has_service:=false
	while at+8<=data.size():
		var type:=data.decode_u16(at);var header:=data.decode_u16(at+2);var size_:=data.decode_u32(at+4)
		if size_<8 or header<8 or header>size_ or at+size_>data.size():return {}
		if type==1:
			if pool_off>=0 or header<28:return {}
			pool_off=at;pool_size=size_;pool_header=header
			var count:=data.decode_u32(at+8);var styles:=data.decode_u32(at+12);var flags:=data.decode_u32(at+16)
			pool_start=data.decode_u32(at+20)
			# Android's actual prebuilt templates have no spans/style data.
			if styles!=0 or count>65535 or header+count*4>pool_start or pool_start>size_:return {}
			utf8=(flags&256)!=0;sorted_flag=flags
			var pool:=data.slice(at,at+size_)
			for i in count:strings.append(_string_at(pool,pool_start+pool.decode_u32(header+i*4),utf8))
		elif type==0x180:
			resource_map=data.slice(at,at+size_)
		elif type==0x102 or type==0x103:
			if header!=16 or size_<24:return {}
			var idx:=data.decode_u32(at+20)
			if idx>=strings.size():return {}
			var tag:=strings[idx]
			if type==0x102:
				if tag=="application" and stack==["manifest"] and insert_at<0:insert_at=at
				stack.append(tag)
				if stack==["manifest","queries","intent","action"]:
					if size_<36:return {}
					var attr_start:=at+16+data.decode_u16(at+24)
					var attr_size:=data.decode_u16(at+26);var count:=data.decode_u16(at+28)
					if attr_size<20 or attr_start+attr_size*count>at+size_:return {}
					for i in count:
						var off:=attr_start+attr_size*i
						var ns:=data.decode_u32(off);var name_idx:=data.decode_u32(off+4);var value:=data.decode_u32(off+16)
						if ns<strings.size() and name_idx<strings.size() and value<strings.size() and strings[ns]==ANDROID_NS and strings[name_idx]=="name" and data[off+15]==3 and strings[value]==SERVICE:has_service=true
			else:
				if stack.is_empty() or stack.back()!=tag:return {}
				if stack==["manifest","queries"]:queries_end=at
				if stack==["manifest"] and insert_at<0:insert_at=at
				stack.pop_back()
		at+=size_
	if at!=data.size() or not stack.is_empty() or pool_off<0 or insert_at<0:return {}
	var name_idx:=strings.find("name");var ns_idx:=strings.find(ANDROID_NS)
	# Preserve the actual Android resource ID for the existing name attribute.
	if name_idx<0 or ns_idx<0 or resource_map.size()<12+name_idx*4 or resource_map.decode_u32(8+name_idx*4)!=0x01010003:return {}
	return {"strings":strings,"pool_off":pool_off,"pool_size":pool_size,"pool_header":pool_header,"pool_start":pool_start,"utf8":utf8,"flags":sorted_flag,"insert_at":insert_at,"queries_end":queries_end,"has_service":has_service,"name":name_idx,"ns":ns_idx}

static func has_query(data:PackedByteArray)->bool:
	var info:=_parse(data)
	return not info.is_empty() and bool(info.has_service)

static func patch(data:PackedByteArray)->PackedByteArray:
	var info:=_parse(data)
	if info.is_empty():push_error("Child mic export: unsupported prebuilt Android manifest; recognition query not inserted.");return PackedByteArray()
	if info.has_service:return PackedByteArray() # idempotent exporter contract
	var strings:Array[String]=info.strings
	var pool_off:int=info.pool_off;var pool_size:int=info.pool_size
	var old_pool:=data.slice(pool_off,pool_off+pool_size)
	var body:=old_pool.slice(info.pool_start)
	var offsets:=old_pool.slice(info.pool_header,info.pool_header+strings.size()*4)
	for value in ["queries","intent","action",SERVICE]:
		if value in strings:continue
		var bytes:=_str_bytes(value,info.utf8)
		if bytes.is_empty():return PackedByteArray()
		var off:=offsets.size();offsets.resize(off+4);offsets.encode_u32(off,body.size())
		strings.append(value);body.append_array(bytes)
	while body.size()%4:body.append(0)
	var pool:=old_pool.slice(0,info.pool_header)
	pool.encode_u32(8,strings.size());pool.encode_u32(16,int(info.flags)&~1)
	pool.encode_u32(20,int(info.pool_header)+offsets.size())
	pool.append_array(offsets);pool.append_array(body);pool.encode_u32(4,pool.size())
	var nodes:=PackedByteArray()
	if int(info.queries_end)<0:nodes.append_array(_start(strings.find("queries")))
	nodes.append_array(_start(strings.find("intent")))
	nodes.append_array(_start(strings.find("action"),info.ns,info.name,strings.find(SERVICE)))
	nodes.append_array(_end(strings.find("action")));nodes.append_array(_end(strings.find("intent")))
	if int(info.queries_end)<0:nodes.append_array(_end(strings.find("queries")))
	var insert:int=info.queries_end if int(info.queries_end)>=0 else info.insert_at
	if insert<pool_off+pool_size:return PackedByteArray()
	var out:=data.slice(0,pool_off);out.append_array(pool)
	out.append_array(data.slice(pool_off+pool_size,insert));out.append_array(nodes);out.append_array(data.slice(insert))
	out.encode_u32(4,out.size())
	if not has_query(out):push_error("Child mic export: query verification failed.");return PackedByteArray()
	return out
