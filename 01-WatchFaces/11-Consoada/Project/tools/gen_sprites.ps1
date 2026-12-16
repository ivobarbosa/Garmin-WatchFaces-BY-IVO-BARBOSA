# Consoada - draws the illustrated sprites (Santa, hat, reindeer, sleigh, sack) and writes one set per screen size:
#   resources\drawables (260 px), resources-round-240x240\drawables, resources-round-280x280\drawables
# Drawn 8x larger, reduced and snapped to the 64-colour MIP palette (binary alpha, no dithering). No Python needed.
# Usage (any folder): powershell -ExecutionPolicy Bypass -File tools\gen_sprites.ps1
# Author: Ivo Barbosa
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$src = @"
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging;
public class Art {
  const int K = 8; Bitmap im; Graphics g;
  static Color RED=C(220,20,20),RDK=C(150,0,0),RLT=C(255,70,60),FUR=C(250,250,250),FSH=C(190,190,200),
    SKN=C(255,170,85),SKD=C(255,170,85),CHK=C(255,140,130),BLK=C(25,25,25),GLD=C(255,200,0);
  public static Color C(int r,int gg,int b){return Color.FromArgb(r,gg,b);}
  Art(int w,int h){im=new Bitmap(w*K,h*K,PixelFormat.Format32bppArgb);g=Graphics.FromImage(im);g.SmoothingMode=SmoothingMode.None;}
  void E(double a,double b,double c,double d,Color q){using(var s=new SolidBrush(q))g.FillEllipse(s,(float)a*K,(float)b*K,(float)(c-a)*K,(float)(d-b)*K);}
  void P(Color q,params double[] p){var a=Pt(p);using(var s=new SolidBrush(q))g.FillPolygon(s,a);}
  static PointF[] Pt(double[] p){var a=new PointF[p.Length/2];for(int i=0;i<a.Length;i++)a[i]=new PointF((float)p[2*i]*K,(float)p[2*i+1]*K);return a;}
  void L(Color q,double wd,params double[] p){using(var e=new Pen(q,(float)wd*K)){e.LineJoin=LineJoin.Round;g.DrawLines(e,Pt(p));}}
  void R(double a,double b,double c,double d,Color q,double r){float D=(float)Math.Min(2*r,Math.Min(c-a,d-b))*K,x=(float)a*K,y=(float)b*K,X=(float)c*K,Y=(float)d*K;
    using(var t=new GraphicsPath())using(var s=new SolidBrush(q)){t.AddArc(x,y,D,D,180,90);t.AddArc(X-D,y,D,D,270,90);t.AddArc(X-D,Y-D,D,D,0,90);t.AddArc(x,Y-D,D,D,90,90);t.CloseFigure();g.FillPath(s,t);}}
  void A(double a,double b,double c,double d,Color q,double wd){using(var e=new Pen(q,(float)wd*K))g.DrawArc(e,(float)(a+wd/2)*K,(float)(b+wd/2)*K,(float)(c-a-wd)*K,(float)(d-b-wd)*K,20,140);}
  public static Bitmap Santa(bool wave,bool ok){ var t=new Art(110,150); double x=110*0.52;
    t.R(x-22,128,x-4,146,BLK,4);t.R(x+4,128,x+24,146,BLK,4);t.R(x-26,140,x-2,148,BLK,3);t.R(x+2,140,x+28,148,BLK,3);
    t.R(x-20,118,x-4,132,RDK,3);t.R(x+5,118,x+21,132,RDK,3);
    t.P(RED,x-30,62,x+30,62,x+38,124,x-38,124);t.P(RDK,x+10,62,x+30,62,x+38,124,x+16,124);t.P(RLT,x-30,62,x-20,62,x-28,124,x-38,124);
    t.R(x-40,116,x+40,128,FUR,6);t.R(x-40,123,x+40,128,FSH,3);t.R(x-5,62,x+5,120,FUR,3);t.R(x+2,62,x+5,120,FSH,1);
    t.R(x-36,92,x+36,102,BLK,2);t.R(x-8,90,x+8,104,GLD,2);t.R(x-4,94,x+4,100,BLK,1);
    t.P(RDK,x+26,66,x+38,70,x+46,104,x+36,108);t.R(x+32,100,x+48,110,FUR,4);t.E(x+33,106,x+49,120,BLK);
    if(wave){t.P(RED,x-22,64,x-36,76,x-50,36,x-38,30);t.P(RLT,x-30,70,x-36,76,x-50,36,x-46,34);t.P(FUR,x-52,36,x-36,30,x-34,38,x-50,44);
      t.E(x-54,14,x-36,34,BLK);t.E(x-57,20,x-50,30,BLK);}
    t.E(x-20,18,x+20,58,SKN);t.E(x+6,22,x+20,56,SKD);
    t.E(x-28,36,x+28,86,FSH);t.E(x-27,34,x+27,82,FUR);t.E(x-22,58,x-2,88,FUR);t.E(x+2,58,x+22,88,FUR);t.E(x-10,66,x+10,94,FUR);
    t.A(x-20,62,x-10,70,FSH,1);t.A(x+8,64,x+18,72,FSH,1);t.A(x-6,78,x+4,86,FSH,1);
    t.E(x-16,24,x+16,52,SKN);t.E(x+6,26,x+16,50,SKD);t.E(x-14,38,x-6,46,CHK);t.E(x+6,38,x+14,46,CHK);
    if(ok){t.E(x-10,32,x-4,39,BLK);t.E(x+4,32,x+10,39,BLK);t.E(x-8,33,x-6,35,Color.White);t.E(x+6,33,x+8,35,Color.White);}
    else{t.A(x-11,30,x-3,38,BLK,2);t.A(x+3,30,x+11,38,BLK,2);}
    t.R(x-12,27,x-3,30,FUR,1);t.R(x+3,27,x+12,30,FUR,1);
    if(ok)t.A(x-7,48,x+7,58,C(170,40,40),2);
    t.E(x-18,42,x+1,51,FUR);t.E(x-1,42,x+18,51,FUR);t.E(x-14,46,x,51,FSH);t.E(x,46,x+14,51,FSH);t.E(x-17,42,x,49,FUR);t.E(x,42,x+17,49,FUR);
    t.E(x-5,38,x+5,47,C(255,160,150));
    t.P(RED,x-22,22,x+22,22,x+40,2,x+16,2,x-4,0);t.P(RDK,x+6,22,x+22,22,x+40,2,x+30,4);
    t.P(RED,x+20,4,x+40,2,x+44,20,x+36,18);t.P(RDK,x+36,10,x+40,2,x+44,20,x+38,20);
    t.E(x+36,18,x+50,32,FUR);t.E(x+43,25,x+50,32,FSH);t.R(x-26,16,x+26,28,FUR,6);t.R(x-24,24,x+26,28,FSH,3);
    if(!ok)t.E(x-3,52,x+3,59,C(120,20,20));
    return t.im; }
  public static Bitmap Hat(){ var t=new Art(70,50);
    t.P(RED,6,36,56,36,50,14,34,4,16,12);t.P(RLT,16,12,26,6,14,36,6,36);t.P(RDK,40,36,56,36,50,14,44,10);
    t.P(RED,34,4,50,6,62,20,58,24,48,14);t.P(RDK,48,14,58,24,62,20,56,14);t.E(54,18,68,32,FUR);t.E(61,25,68,32,FSH);
    t.R(2,32,60,46,FUR,7);t.R(4,41,60,46,FSH,3);foreach(int x in new[]{12,26,40,52})t.E(x,35,x+5,39,FSH); return t.im; }
  public static Bitmap Deer(bool green){ var t=new Art(94,110); Color b=green?C(85,170,85):C(170,85,0),k=green?C(0,120,60):C(85,0,0),l=green?C(170,255,170):C(255,170,85),n=C(255,170,85),f=C(40,25,10);
    t.L(k,4,18,74,16,92,18,104);t.L(k,4,60,74,64,92,62,104);t.E(14,102,22,107,f);t.E(58,102,66,107,f);
    t.E(8,56,70,84,b);t.E(14,72,60,84,k);t.E(8,56,70,80,b);t.E(4,56,16,64,l);
    t.L(b,4.5,26,76,24,94,26,106);t.L(b,4.5,54,76,56,94,54,106);t.E(21,103,30,109,f);t.E(50,103,59,109,f);
    if(green)foreach(var q in new[]{new[]{22,62},new[]{32,60},new[]{42,64},new[]{28,68},new[]{52,62}})t.E(q[0],q[1],q[0]+4,q[1]+3,l);
    t.P(b,56,62,68,58,76,30,64,30);t.E(60,18,82,38,b);t.E(72,28,90,40,b);t.E(84,30,92,38,C(255,20,20));
    t.E(66,24,71,29,C(20,20,20));t.E(67,25,69,27,Color.White);t.E(58,20,66,26,k);
    t.L(n,2.5,66,20,60,6,54,0);t.L(n,2,62,10,68,2);t.L(n,2,58,4,50,4);t.L(n,2.5,74,19,80,6,88,0);t.L(n,2,78,10,72,2);t.L(n,2,82,4,90,6);
    t.P(RED,56,48,72,40,74,46,58,54);t.P(RED,58,50,62,50,60,62,56,62); return t.im; }
  public static Bitmap Sleigh(){ var t=new Art(110,60); Color w=C(170,90,40),k=C(85,0,0),o=C(255,200,0);
    t.P(w,14,10,90,22,96,44,20,44,10,28);t.P(k,14,10,30,12,28,44,20,44,10,28);t.L(o,2,16,30,92,32);
    t.L(C(255,170,85),3,4,54,100,54,108,48,104,40);t.L(k,3,30,44,30,54);t.L(k,3,80,44,80,54); return t.im; }
  public static Bitmap Sack(){ var t=new Art(50,60); Color w=C(170,85,0);
    t.E(4,14,46,58,w);t.E(24,18,46,58,C(85,0,0));t.P(w,18,4,32,4,30,18,20,18);t.P(RED,17,14,33,14,33,18,17,18);
    t.E(14,0,22,8,C(0,170,85));t.E(26,0,36,8,RED); return t.im; }
  // crop (design units), mirror, reduce to w x h, rotate (degrees clockwise, the canvas grows), snap to 64 colours
  public static void Save(Bitmap a,double cropH,bool mirror,double w,double h,double deg,string path){
    if(cropH>0)a=a.Clone(new Rectangle(0,0,a.Width,(int)(cropH*K)),a.PixelFormat);
    if(mirror){a=new Bitmap(a);a.RotateFlip(RotateFlipType.RotateNoneFlipX);}
    double q=deg*Math.PI/180; int W=(int)Math.Round(w*Math.Cos(q)+h*Math.Sin(q)),H=(int)Math.Round(w*Math.Sin(q)+h*Math.Cos(q));
    // box filter over premultiplied colour: 6x6 samples a pixel
    var o=new Bitmap(W,H,PixelFormat.Format32bppArgb); const int N=6;
    for(int y=0;y<H;y++)for(int x=0;x<W;x++){ double r=0,gg=0,b=0,al=0;
      for(int j=0;j<N;j++)for(int i=0;i<N;i++){ double px=x+(i+.5)/N-W/2.0,py=y+(j+.5)/N-H/2.0;
        double u=(px*Math.Cos(q)+py*Math.Sin(q)+w/2)/w*a.Width,v=(-px*Math.Sin(q)+py*Math.Cos(q)+h/2)/h*a.Height;
        if(u<0||v<0||u>=a.Width||v>=a.Height)continue; var c=a.GetPixel((int)u,(int)v); if(c.A==0)continue; r+=c.R;gg+=c.G;b+=c.B;al++; }
      if(al/(N*N)*255>110)o.SetPixel(x,y,C(S(r/al),S(gg/al),S(b/al))); }
    o.Save(path,ImageFormat.Png); }
  static int S(double v){return (int)Math.Round(v/85)*85;}
}
"@
if ($PSVersionTable.PSVersion.Major -ge 6) { throw "Run with Windows PowerShell (powershell.exe)" }
Add-Type -TypeDefinition $src -ReferencedAssemblies System.Drawing
$wave = [Art]::Santa($true, $true)
$sprites = @(   # id, picture, crop height, mirrored, width and height on a 260 px screen, degrees
    @("SantaL", $wave, 0, $false, 110, 150, 0), @("SantaR", $wave, 0, $false, 70, 95, 0),
    @("SantaM", $wave, 0, $false, 52, 71, 0), @("SantaS", $wave, 0, $false, 44, 60, 0),
    @("HeadOk", [Art]::Santa($false, $true), 96, $false, 92, 80, 0), @("HeadTired", [Art]::Santa($false, $false), 96, $false, 92, 80, 0),
    @("Hat", [Art]::Hat(), 0, $false, 64, 46, 14),
    @("DeerGreen", [Art]::Deer($true), 0, $false, 56, 68, 0), @("DeerBrown", [Art]::Deer($false), 0, $true, 62, 76, 0),
    @("Sleigh", [Art]::Sleigh(), 0, $true, 96, 52, 0), @("Sack", [Art]::Sack(), 0, $false, 40, 48, 0), @("SackS", [Art]::Sack(), 0, $false, 34, 40, 0))
$project = Split-Path $PSScriptRoot -Parent
foreach ($size in 240, 260, 280) {
    $dir = Join-Path $project $(if ($size -eq 260) { "resources\drawables" } else { "resources-round-${size}x${size}\drawables" })
    New-Item -ItemType Directory -Force $dir | Out-Null
    $xml = "<!-- Generated by tools\gen_sprites.ps1 - do not edit by hand -->`n<drawables>`n"; $f = $size / 260
    foreach ($s in $sprites) {
        $file = "sprite_" + $s[0].ToLower() + ".png"
        [Art]::Save($s[1], $s[2], $s[3], [Math]::Round($s[4] * $f), [Math]::Round($s[5] * $f), $s[6], (Join-Path $dir $file))
        $xml += "    <bitmap id=`"$($s[0])`" filename=`"$file`" dithering=`"none`"/>`n"
    }
    [IO.File]::WriteAllText((Join-Path $dir "sprites.xml"), $xml + "</drawables>`n", (New-Object Text.UTF8Encoding($false)))
}
