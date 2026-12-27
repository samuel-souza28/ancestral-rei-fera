// malha texturizada: escreve (sem misturar) numa camada RGBA premultiplicada; amostra bilinear
#include <math.h>
#include <stdint.h>
static inline void am(const float*t,int w,int h,float x,float y,float*o){ if(x<0)x=0;if(y<0)y=0;if(x>w-1.001f)x=w-1.001f;if(y>h-1.001f)y=h-1.001f;int i=(int)x,j=(int)y;float a=x-i,b=y-j;const float*p=t+4*(j*w+i);for(int k=0;k<4;k++)o[k]=(p[k]*(1-a)+p[k+4]*a)*(1-b)+(p[k+4*w]*(1-a)+p[k+4*w+4]*a)*b;}
void malha(const float*tex,int tw,int th,const float*src,const float*dst,int gw,int gh,float*out,int W,int H){
 for(int j=0;j<gh-1;j++)for(int i=0;i<gw-1;i++){int q[4]={j*gw+i,j*gw+i+1,(j+1)*gw+i,(j+1)*gw+i+1};int T[2][3]={{q[0],q[1],q[2]},{q[1],q[3],q[2]}};
  for(int t=0;t<2;t++){const float*A=dst+2*T[t][0],*B=dst+2*T[t][1],*C=dst+2*T[t][2];const float*a=src+2*T[t][0],*b=src+2*T[t][1],*c=src+2*T[t][2];float d=(B[0]-A[0])*(C[1]-A[1])-(C[0]-A[0])*(B[1]-A[1]);if(fabsf(d)<1e-6f)continue;
   float x0=fminf(A[0],fminf(B[0],C[0])),x1=fmaxf(A[0],fmaxf(B[0],C[0])),y0=fminf(A[1],fminf(B[1],C[1])),y1=fmaxf(A[1],fmaxf(B[1],C[1]));int X0=(int)floorf(x0),X1=(int)ceilf(x1),Y0=(int)floorf(y0),Y1=(int)ceilf(y1);if(X0<0)X0=0;if(Y0<0)Y0=0;if(X1>W-1)X1=W-1;if(Y1>H-1)Y1=H-1;
   for(int y=Y0;y<=Y1;y++)for(int x=X0;x<=X1;x++){float u=((x-A[0])*(C[1]-A[1])-(C[0]-A[0])*(y-A[1]))/d,v=((B[0]-A[0])*(y-A[1])-(x-A[0])*(B[1]-A[1]))/d;if(u<-1e-4f||v<-1e-4f||u+v>1.0001f)continue;float o[4];am(tex,tw,th,a[0]+u*(b[0]-a[0])+v*(c[0]-a[0]),a[1]+u*(b[1]-a[1])+v*(c[1]-a[1]),o);float*p=out+4*(y*W+x);if(o[3]>=p[3]*.999f||o[3]>.5f)for(int k=0;k<4;k++)p[k]=o[k];}}}}
void sobre(const float*c,float*o,int n){for(int i=0;i<n;i++){float a=1-c[4*i+3];for(int k=0;k<4;k++)o[4*i+k]=c[4*i+k]+o[4*i+k]*a;}}
