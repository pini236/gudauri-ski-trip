# Copernicus GLO-30 -> UTM-offset grids: mid (10 m, 4096^2, centre 0,+4000), far (80 m, 2048^2, centre 0,+12000)
import numpy as np,rasterio,time
from pyproj import Transformer
from scipy.ndimage import map_coordinates,spline_filter
from concurrent.futures import ThreadPoolExecutor
LAT0,LON0=42.51,44.495
f=Transformer.from_crs('EPSG:4326','EPSG:32638',always_xy=True); inv=Transformer.from_crs('EPSG:32638','EPSG:4326',always_xy=True)
E0,N0=f.transform(LON0,LAT0)
t=time.time()
# mosaic 43..46E, 42..44N at 1 arcsec, pixel centres (Copernicus: pixel-is-point like, half pixel offset per transform)
M=np.zeros((7200,10800),np.float32); 
for i,lat in enumerate((43,42)):
    for j,lon in enumerate((43,44,45)):
        with rasterio.open(f'data/N{lat}_00_E{lon:03d}.tif') as d:
            T=d.transform; a=d.read(1)
            if i==0 and j==0: T0=T; print(T,a.shape,d.crs)
            M[i*3600:(i+1)*3600,j*3600:(j+1)*3600]=a
print(M.min(),M.max(),time.time()-t)
np.save('data/cop_mosaic.npy',M)
def grid(cx,cy,half,n):
    r=2*half/n; x=cx-half+(np.arange(n)+.5)*r; y=cy+half-(np.arange(n)+.5)*r
    return x,y,r
def sample(C,x,y):
    out=np.zeros((len(y),len(x)),np.float32)
    def row(k):
        s=slice(k,min(k+128,len(y))); X,Y=np.meshgrid(x+E0,y[s]+N0)
        lo,la=inv.transform(X,Y); c=(lo-T0.c)/T0.a-.5; rr=(la-T0.f)/T0.e-.5
        out[s]=map_coordinates(C,[rr,c],order=3,prefilter=False,mode='nearest')
    with ThreadPoolExecutor(4) as ex: list(ex.map(row,range(0,len(y),128)))
    return out
C=spline_filter(M,order=3,output=np.float32); print('spline',time.time()-t)
x,y,r=grid(0,4000,20480,4096); H=sample(C,x,y); np.save('out/h_mid0.npy',H); print('mid',H.shape,H.min(),H.max(),time.time()-t)
from scipy.ndimage import gaussian_filter
F=gaussian_filter(M,(1.0,1.0)); CF=spline_filter(F,order=3,output=np.float32)
x,y,r=grid(0,12000,81920,2048); H=sample(CF,x,y); np.save('out/h_far0.npy',H); print('far',H.shape,H.min(),H.max(),time.time()-t)
