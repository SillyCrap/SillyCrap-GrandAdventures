#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <unordered_map>
#include <array>
#include <algorithm>
#include <cmath>
#include <string>
#include <iomanip>
#include <cstdint>
using namespace std;
struct Cluster{double x=0,y=0,z=0;int n=0;};
int main(int argc,char**argv){
 if(argc<5)return 2;
 ifstream src(argv[1]);ofstream faceTmp(string(argv[2])+".faces");string l;
 double step=stod(argv[3]);
 vector<Cluster> groups;unordered_map<uint64_t,uint32_t> cells;
 vector<uint32_t> remap; remap.push_back(0);
 vector<array<float,2>> uv;uv.push_back({0,0});
 vector<uint32_t> outUv(1,0);vector<array<float,2>> outUVValues;
 unordered_map<uint64_t,uint32_t> faceKeys;uint64_t origFaces=0,faces=0;
 while(getline(src,l)){
  if(l.rfind("v ",0)==0){
   double x,y,z;sscanf(l.c_str()+2,"%lf %lf %lf",&x,&y,&z);
   auto q=[&](double x){return uint64_t(int(floor(x/step))+1048576);};
   uint64_t key=q(x)|(q(y)<<21)|(q(z)<<42);
   auto it=cells.find(key);uint32_t id;
   if(it==cells.end()){groups.push_back({});id=groups.size();cells.emplace(key,id);}else{id=it->second;}
   auto &g=groups[id-1];g.x+=x;g.y+=y;g.z+=z;g.n++;remap.push_back(id);
  }else if(l.rfind("vt ",0)==0){
   float u,v;sscanf(l.c_str()+3,"%f %f",&u,&v);uv.push_back({u,v});outUv.push_back(0);
  }else if(l.rfind("f ",0)==0){
   int v[3],t[3],n[3];int cnt=sscanf(l.c_str()+2,"%d/%d/%d %d/%d/%d %d/%d/%d",&v[0],&t[0],&n[0],&v[1],&t[1],&n[1],&v[2],&t[2],&n[2]);if(cnt!=9){cerr<<"Unexpected face format."<<endl;return 3;}
   origFaces++;uint32_t a=remap.at(v[0]),b=remap.at(v[1]),c=remap.at(v[2]);if(a==b||a==c||b==c)continue;
   array<uint32_t,3> sorted{a,b,c};sort(sorted.begin(),sorted.end());
   uint64_t key=uint64_t(sorted[0])|(uint64_t(sorted[1])<<21)|(uint64_t(sorted[2])<<42);
   if(faceKeys.count(key))continue;faceKeys[key]=1;
   for(int i=0;i<3;i++) if(!outUv.at(t[i])){outUVValues.push_back(uv.at(t[i]));outUv[t[i]]=outUVValues.size();}
   faceTmp<<"f "<<a<<"/"<<outUv[t[0]]<<" "<<b<<"/"<<outUv[t[1]]<<" "<<c<<"/"<<outUv[t[2]]<<"\n";faces++;
  }
 }
 faceTmp.close();ofstream out(argv[2]);out<<setprecision(8)<<"# Non-destructive source-grid runtime derivative\nmtllib "<<argv[4]<<"\no "<<argv[4]<<"\n";
 for(auto &g:groups)out<<"v "<<g.x/g.n<<" "<<g.y/g.n<<" "<<g.z/g.n<<"\n";
 for(auto &t:outUVValues)out<<"vt "<<t[0]<<" "<<t[1]<<"\n";
 out<<"usemtl Material\ns 1\n";ifstream fp(string(argv[2])+".faces");out<<fp.rdbuf();
 cout<<"Source "<<remap.size()-1<<" vertices, "<<origFaces<<" triangles; clustered "<<groups.size()<<" vertices, "<<faces<<" triangles, "<<outUVValues.size()<<" retained source UV indices\n";
}
