import json,re
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Rectangle
from matplotlib.colors import LightSource
import numpy as np
from pathlib import Path
p=Path(__file__).parent/'project'
d=json.load(open(p/'site_map_middle_data.json')); route=json.load(open(p/'route_final_candidate.json'))
row=route['candidate'][1]; floor=np.asarray(d['floor']); xs=np.unique(floor[:,0]);zs=np.unique(floor[:,1]);a=np.full((len(zs),len(xs)),np.nan);a[np.searchsorted(zs,floor[:,1]),np.searchsorted(xs,floor[:,0])]=floor[:,2]
rgb=LightSource(azdeg=300,altdeg=38).shade(np.nan_to_num(a,nan=np.nanmin(a)),cmap=plt.get_cmap('terrain'),vert_exag=.45,blend_mode='soft')
fig,ax=plt.subplots(figsize=(12,9),layout='constrained');fig.patch.set_facecolor('#eef1f2')
ax.imshow(rgb,origin='lower',extent=(xs[0]-.25,xs[-1]+.25,zs[0]-.25,zs[-1]+.25),alpha=.72)
ax.contour(xs,zs,a,levels=np.arange(65,125,2.5),colors='#4b5662',alpha=.27,linewidths=.6)
trees=[v for v in d['scatter'] if v[0] in ('pine','tall pine','leaning pine')]
rocks=[v for v in d['scatter'] if v[0] not in ('pine','tall pine','leaning pine','snow bank','drift','dry bush')]
snow=[v for v in d['scatter'] if v[0] in ('snow bank','drift')]
for vs,color,m,size,label in [(trees,'#224933','^',24,'Authored pine roots (retained)'),(rocks,'#58565b','o',13,'Authored rock roots (retained)'),(snow,'#91b5d0','.',19,'Authored snow scatter (retained)')]:
 if vs:ax.scatter([x[1] for x in vs],[x[3] for x in vs],color=color,marker=m,s=size,label=label,alpha=.85,zorder=3)
road=np.array([[-158,-508],[-120,-552],[-50,-570],[-8,-576]])
ax.plot(road[:,0],road[:,1],color='#e8e3d0',lw=10,solid_capstyle='round',label='Existing HighMountain trail',zorder=4);ax.plot(road[:,0],road[:,1],color='#786e54',lw=1.4,ls='--',zorder=5)
ax.add_patch(Rectangle((-108,-566),25,15,facecolor='#b96136',alpha=.17,edgecolor='#ad683a',lw=1.2,label='Existing snow encounter stretch'))
ax.add_patch(Rectangle((-80,-670),67,107,facecolor='#69566c',alpha=.12,edgecolor='#69566c',lw=.8,label='Existing mansion approach extent'))
def vec(s):return np.array([float(x) for x in re.findall(r'[-\d.]+',s)])
r=np.array([vec(x)[[0,2]] for x in route['route']]);ax.plot(r[:,0],r[:,1],color='#1269ba',lw=3,zorder=7,label='Native route, both source-sized hero bodies')
center=vec(row[3]);yaw=np.deg2rad(row[5]);right=np.array([np.cos(yaw),-np.sin(yaw)]);front=np.array([np.sin(yaw),np.cos(yaw)])
pts=np.array([center+x*right+z*front for x,z in [(-4.437099,-1.251214),(4.43759,-1.251214),(4.43759,1.940001),(-4.437099,1.940001)]])
ax.add_patch(Polygon(pts,facecolor='#e8b9ef',alpha=.79,edgecolor='#7932a8',lw=2,zorder=8,label='Candidate exact gateway AABB (held)'))
ret=vec(row[6])[[0,2]]
ax.annotate('',xy=ret,xytext=center,arrowprops=dict(arrowstyle='->',color='#792592',lw=2.6),zorder=10);ax.scatter([ret[0]],[ret[1]],marker='D',s=55,c='#f8f8fc',edgecolor='#842595',zorder=11,label='Native checked offset return pad')
drift=(-64.75372,-529.1932);ax.scatter([drift[0]],[drift[1]],marker='*',s=100,c='#d5ebff',edgecolor='#395a85',zorder=12,label='Previously intersecting drift, now clear')
ax.annotate('Hall of Mirrors candidate\n−61.75, −527\nNo tree/rock/drift moves\nActual gate steps tested',xy=center,xytext=(-80,-516),arrowprops=dict(arrowstyle='-',color='#6c287c'),fontsize=10,fontweight='bold',bbox=dict(boxstyle='round,pad=.35',fc='#faf4fb',ec='#7c3e93'),ha='left',zorder=13)
ax.annotate('Existing trail start\n−96, −558',xy=r[0],xytext=(-119,-570),arrowprops=dict(arrowstyle='-',color='#1869b4'),fontsize=9,bbox=dict(boxstyle='round',fc='white',ec='#9ab9d7'),zorder=13)
ax.set(xlim=(-126,-42),ylim=(-578,-507),xlabel='World X (metres)',ylabel='World Z (metres)',aspect='equal');ax.invert_yaxis();ax.grid(alpha=.16,lw=.5)
ax.set_title('Hall of Mirrors • sheltered north-side ledge',loc='left',fontsize=18,fontweight='bold',pad=16)
fig.text(.018,.013,'Scoped native survey from exact baked floor and authored transforms. Route and gate tests are not a full Main run or a placed campaign portal.',fontsize=8,color='#454c5c')
ax.legend(loc='upper left',fontsize=8,framealpha=.94)
fig.savefig(Path(__file__).parent/'hall-middle-site-map.png',dpi=180)
