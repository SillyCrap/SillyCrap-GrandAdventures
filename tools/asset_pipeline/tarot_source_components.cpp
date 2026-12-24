#include <iostream>
#include <fstream>
#include <vector>
#include <array>
#include <string>
#include <algorithm>
#include <unordered_map>
using namespace std;
int main(int argc,char** argv){
 ifstream f(argv[1]); string l;vector<array<float,3>> v(1);vector<int> p(1),sz(1,1);
 auto root=[&](int a){while(p[a]!=a){p[a]=p[p[a]];a=p[a];}return a;};
 while(getline(f,l)){
  if(l.rfind("v ",0)==0){float x,y,z;sscanf(l.c_str()+2,"%f %f %f",&x,&y,&z);v.push_back({x,-z,y});p.push_back(p.size());sz.push_back(1);}
  else if(l.rfind("f ",0)==0){int a,b,c,t,n; if(sscanf(l.c_str()+2,"%d/%d/%d %d/%d/%d %d/%d/%d",&a,&t,&n,&b,&t,&n,&c,&t,&n)!=9)return 3;for(int k:{b,c}){int u=root(a),z=root(k);if(u==z)continue;if(sz[u]<sz[z])swap(u,z);p[z]=u;sz[u]+=sz[z];}}
 }
 unordered_map<int,int> sizes,eyesL,eyesR;
 array<float,3> lo=v[1],hi=v[1];
 for(size_t i=1;i<v.size();i++)for(int j=0;j<3;j++){lo[j]=min(lo[j],v[i][j]);hi[j]=max(hi[j],v[i][j]);}
 for(size_t i=1;i<v.size();i++){
  int r=root(i);sizes[r]++;
  float x=v[i][0]-(lo[0]+hi[0])/2,y=v[i][1]-(lo[1]+hi[1])/2,z=v[i][2]-lo[2];
  if(y<-.25 && z>1.39 && z<1.53){if(x>.025&&x<.125)eyesL[r]++;if(x<-.025&&x>-.125)eyesR[r]++;}
 }
 cout<<"source components "<<sizes.size()<<" vertices "<<v.size()-1<<"\n";
 for(auto m:{sizes,eyesL,eyesR}){vector<pair<int,int>> s;for(auto k:m)s.push_back({k.second,k.first});sort(s.rbegin(),s.rend());for(size_t i=0;i<min<size_t>(s.size(),10);i++)cout<<s[i].second<<":"<<s[i].first<<" ";cout<<"\n";}
}
