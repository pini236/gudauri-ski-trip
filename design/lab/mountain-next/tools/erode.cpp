// Detail for the drawn mountain: seeded relief + droplet erosion on an 8 m grid, kept as a high-pass on top of the real heights.
// in: h.f32 (N*N metres), prot.f32 (0..1, 1 = keep the ground as measured). out: hd.f32, ao.f32
#include <cstdio>
#include <vector>
#include <cmath>
#include <random>
#include <algorithm>
#include <thread>
using namespace std; typedef vector<float> V; int N; const float C=8.f;
V rd(const char*f){V v(N*N);FILE*p=fopen(f,"rb");if(fread(v.data(),4,N*N,p)!=(size_t)N*N)puts("short");fclose(p);return v;}
void wr(const char*f,V&v){FILE*p=fopen(f,"wb");fwrite(v.data(),4,N*N,p);fclose(p);}
float hs(int x,int y,int s){unsigned h=x*374761393u+y*668265263u+s*982451653u;h=(h^(h>>13))*1274126177u;return ((h^(h>>16))&0xffffff)/16777215.f;}
float vn(float x,float y,int s){int i=floor(x),j=floor(y);float a=x-i,b=y-j;a=a*a*a*(a*(a*6-15)+10);b=b*b*b*(b*(b*6-15)+10);
 return (hs(i,j,s)*(1-a)+hs(i+1,j,s)*a)*(1-b)+(hs(i,j+1,s)*(1-a)+hs(i+1,j+1,s)*a)*b;}
V blur(const V&s,int r){V t(N*N),o(N*N);for(int p=0;p<2;p++){const V&a=p?o:s;
 for(int y=0;y<N;y++){double q=0;for(int k=-r;k<=r;k++)q+=a[y*N+clamp(k,0,N-1)];for(int x=0;x<N;x++){t[y*N+x]=q/(2*r+1);q+=a[y*N+min(x+r+1,N-1)]-a[y*N+max(x-r,0)];}}
 for(int x=0;x<N;x++){double q=0;for(int k=-r;k<=r;k++)q+=t[clamp(k,0,N-1)*N+x];for(int y=0;y<N;y++){o[y*N+x]=q/(2*r+1);q+=t[min(y+r+1,N-1)*N+x]-t[max(y-r,0)*N+x];}}}return o;}
int main(int c,char**v){N=atoi(v[1]);V h=rd("h.f32"),pr=rd("prot.f32"),e(N*N);
 for(int y=0;y<N;y++)for(int x=0;x<N;x++){int i=y*N+x;int xa=max(x-3,0),xb=min(x+3,N-1),ya=max(y-3,0),yb=min(y+3,N-1);
  float sx=(h[y*N+xb]-h[y*N+xa])/((xb-xa)*C),sy=(h[yb*N+x]-h[ya*N+x])/((yb-ya)*C),s=hypot(sx,sy);float st=clamp((s-.32f)/.5f,0.f,1.f);st=st*st*(3-2*st);
  float r=0,a=1,f=1/210.f,w=0;for(int o=0;o<5;o++){float n=1-fabs(2*vn(x*C*f+17*o,y*C*f-9*o,o)-1);r+=a*n*n;w+=a;a*=.5;f*=2.07;}
  float g=vn(x*C/170,y*C/170,40)*.6f+vn(x*C/64,y*C/64,41)*.3f+vn(x*C/28,y*C/28,42)*.1f;
  e[i]=h[i]+(r/w-.4f)*46*st+(g-.5f)*5.5f*(1-st)*min(1.f,s*5+.25f);}
 // droplets
 mt19937 R(7);uniform_real_distribution<float>U(0,1);long D=5200000;
 for(long d=0;d<D;d++){float x=U(R)*(N-3)+1,y=U(R)*(N-3)+1,dx=0,dy=0,sp=1,w=1,s=0;
  for(int k=0;k<48;k++){int i=x,j=y;float a=x-i,b=y-j;int q=j*N+i;float h00=e[q],h10=e[q+1],h01=e[q+N],h11=e[q+N+1];
   float gx=(h10-h00)*(1-b)+(h11-h01)*b,gy=(h01-h00)*(1-a)+(h11-h10)*a,H=(h00*(1-a)+h10*a)*(1-b)+(h01*(1-a)+h11*a)*b;
   dx=dx*.12f-gx*.88f;dy=dy*.12f-gy*.88f;float l=hypot(dx,dy);if(l<1e-5)break;dx/=l;dy/=l;float nx=x+dx,ny=y+dy;if(nx<1||ny<1||nx>N-3||ny>N-3)break;
   int I=nx,J=ny;float A=nx-I,B=ny-J;int Q=J*N+I;float H2=(e[Q]*(1-A)+e[Q+1]*A)*(1-B)+(e[Q+N]*(1-A)+e[Q+N+1]*A)*B,dh=H2-H;
   float cap=max(-dh*.12f,.01f)*sp*w*2.6f;
   if(s>cap||dh>0){float dep=dh>0?min(dh,s):(s-cap)*.22f;s-=dep;e[q]+=dep*(1-a)*(1-b);e[q+1]+=dep*a*(1-b);e[q+N]+=dep*(1-a)*b;e[q+N+1]+=dep*a*b;}
   else{float er=min((cap-s)*.24f,-dh);s+=er;
     static const int ox[9]={0,1,0,1,-1,2,0,1,0},oy[9]={0,0,1,1,0,0,-1,-1,2};static const float ww[9]={.2,.2,.2,.2,.04,.04,.04,.04,.04};
     for(int t=0;t<9;t++){int p=(j+oy[t])*N+i+ox[t];if(p>=0&&p<N*N)e[p]-=er*ww[t];}}
   sp=sqrt(max(0.f,sp*sp-dh*.35f));sp=min(sp,6.f);w*=.975f;x=nx;y=ny;}}
 // only the detail: the wide shape stays the measured one
 V df(N*N);for(int i=0;i<N*N;i++)df[i]=e[i]-h[i];V lo=blur(df,16);V o(N*N);
 for(int y=0;y<N;y++)for(int x=0;x<N;x++){int i=y*N+x;float k=min(min(x,y),min(N-1-x,N-1-y))/90.f;k=min(k,1.f);
  float q=clamp(df[i]-lo[i],-24.f,20.f);int a0=max(x-6,0),a1=min(x+6,N-1),b0=max(y-6,0),b1=min(y+6,N-1);float g=hypot((h[y*N+a1]-h[y*N+a0])/((a1-a0)*C),(h[b1*N+x]-h[b0*N+x])/((b1-b0)*C));float c=clamp((g-.33f)/.42f,0.f,1.f);c=.16f+.84f*c*c*(3-2*c);
  o[i]=h[i]+q*c*(1-pr[i]*.93f)*k;}
 wr("hd.f32",o);
 // sky visibility, 16 directions to 2 km
 V ao(N*N);auto job=[&](int t){for(int y=t;y<N;y+=4)for(int x=0;x<N;x++){float s=0;for(int d=0;d<16;d++){float a=(d+.5f)*6.2831853f/16,cx=cos(a),cy=sin(a),m=0;
  for(float r=1;r<250;r=r*1.32f+.6f){int X=x+cx*r,Y=y+cy*r;if(X<0||Y<0||X>=N||Y>=N)break;m=max(m,(o[Y*N+X]-o[y*N+x])/(r*C));}s+=1-m*m/(1+m*m);}ao[y*N+x]=s/16;}};
 vector<thread>T;for(int t=0;t<4;t++)T.emplace_back(job,t);for(auto&t:T)t.join();wr("ao.f32",ao);
 float mx=0;double ab=0;for(int i=0;i<N*N;i++){mx=max(mx,fabs(o[i]-h[i]));ab+=fabs(o[i]-h[i]);}printf("detail max %.1f mean %.2f m\n",mx,ab/N/N);}
