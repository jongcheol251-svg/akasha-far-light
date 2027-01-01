const fs=require('fs'),{sin,cos,PI,sqrt}=Math,rev=+process.argv[2]
let g={asset:{version:'2.0'},scene:0,scenes:[{nodes:[]}],nodes:[],meshes:[],accessors:[],bufferViews:[],materials:[]},bin=Buffer.alloc(0)
function mat(name,col,em=[0,0,0]){g.materials.push({name,doubleSided:true,pbrMetallicRoughness:{baseColorFactor:[...col,1],roughnessFactor:.84,metallicFactor:0},emissiveFactor:em})}
let groups,offset
function part(name,translation){offset=translation;groups=[[],[],[],[]];g.scenes[0].nodes.push(g.nodes.length);g.nodes.push({name,mesh:g.meshes.length,translation});g.meshes.push({name,primitives:[]})}
function acc(v){let b=Buffer.from(new Float32Array(v).buffer),min=[Infinity,Infinity,Infinity],max=min.map(x=>-x);v.forEach((x,i)=>{min[i%3]=Math.min(min[i%3],x);max[i%3]=Math.max(max[i%3],x)});g.bufferViews.push({buffer:0,byteOffset:bin.length,byteLength:b.length});bin=Buffer.concat([bin,b]);return g.accessors.push({bufferView:g.bufferViews.length-1,componentType:5126,count:v.length/3,type:'VEC3',min,max})-1}
function end(){groups.forEach((arr,material)=>{if(arr.length)g.meshes.at(-1).primitives.push({material,attributes:{POSITION:acc(arr.flatMap(t=>t[0])),NORMAL:acc(arr.flatMap(t=>t[1]))}})})}
function tri(m,a,b,c){let u=b.map((x,i)=>x-a[i]),v=c.map((x,i)=>x-a[i]),n=u.map((_,i)=>u[(i+1)%3]*v[(i+2)%3]-u[(i+2)%3]*v[(i+1)%3]),h=Math.hypot(...n);if(h<1e-8)return;for(let pt of [a,b,c])groups[m].push([pt.map((x,i)=>x-offset[i]-(offset[2]&&i===2?.46*pt[1]**2:0)),n.map(x=>x/h)])}
function quad(m,a,b,c,d){tri(m,a,b,c);tri(m,a,c,d)}
function orb(m,x,y,z,w,h,t,N=12,K=8,p=1){function pt(i,j){let a=i*2*PI/N,b=j*PI/K,r=sin(b)**p;return [x+w*r*cos(a),y+h*cos(b),z+t*r*sin(a)]}for(let i=0;i<N;i++)for(let j=0;j<K;j++)quad(m,pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1))}
function unit(a){let h=Math.hypot(...a);return a.map(v=>v/h)}
function cross(a,b){return a.map((v,i)=>a[(i+1)%3]*b[(i+2)%3]-a[(i+2)%3]*b[(i+1)%3])}
function tube(rows,m,n=8,ref=[0,0,1]){
let pts=rows.map(([x,y,z,r,t=r],i)=>{
let a=rows[Math.max(0,i-1)],b=rows[Math.min(i+1,rows.length-1)],w=unit(b.slice(0,3).map((v,j)=>v-a[j])),u=unit(cross(w,ref)),v=cross(w,u)
return Array.from({length:n},(_,k)=>[x,y,z].map((p,j)=>p+r*cos(k*2*PI/n)*u[j]+t*sin(k*2*PI/n)*v[j]))})
for(let i=1;i<pts.length;i++)for(let j=0;j<n;j++){let k=(j+1)%n;quad(Array.isArray(m)?m[i-1]:m,pts[i-1][j],pts[i-1][k],pts[i][k],pts[i][j])}
for(let i of [0,pts.length-1])for(let j=1;j<n-1;j++){let q=[pts[i][0],pts[i][j],pts[i][j+1]];tri(Array.isArray(m)?m[i?m.length-1:0]:m,...(i?q:q.reverse()))}}
const O=[0,0,0]
const name=process.argv[2]
if(name=='war_drum'){
mat('lacquer',[.527,.018,.036]);mat('hide',[.957,.719,.421]);mat('iron',[.045,.043,.079]);mat('gold',[.98,.456,.059])
let H=1.43
function ring(a,r,z){return [r*cos(a),H+r*sin(a),z]}
part('barrel',O)
tube([[-.0,H,-.54,.889],[0,H,-.455,.95],[0,H,0,1.04],[0,H,.455,.95],[0,H,.54,.889]],0,24,[0,1,0])
for(let side of [-1,1]){
tube([[0,H,side*.448,.962],[0,H,side*.499,.988],[0,H,side*.55,.977],[0,H,side*.578,.886]],[2,1,1],24,[0,1,0])
for(let i=0;i<18;i++){let a=i*PI/9;orb(2,...ring(a,.861,side*.579),.062,.062,.049,6,3)}
}
end()
part('cord',O)
for(let i=0;i<16;i++){
let a=i*PI/8,s=i%2?1:-1
tube([[...ring(a,.971,.473*s),.049],[...ring(a+PI/16,1.055,0),.063],[...ring(a+PI/8,.971,-.473*s),.049]],1,6,[1,0,0])}
end()
part('eddies',O)
for(let [x,y,r,b] of [[-.374,.212,.32,.15],[.374,.232,.304,1.89],[0,-.372,.325,4.4]]){
function spiral(i,s){let t=i/24,a=b+t*PI*2.47,h=r*(.095+t*.91)+s*(.019+.062*sin(t*PI)**.6);return [x+h*cos(a),H+y+h*sin(a),.586]}
for(let i=0;i<24;i++)quad(0,spiral(i,-1),spiral(i,1),spiral(i+1,1),spiral(i+1,-1))}
end()
part('stand',O)
for(let s of [-1,1]){
tube([[s*.81,0,0,.21,.47],[s*.81,.105,0,.238,.5],[s*.81,.2,0,.175,.417],[s*.604,.51,0,.106,.29],[s*.72,.814,0,.156,.305]], [2,3,3,3],8)
orb(2,s*.714,.583,.29,.061,.061,.044,6,3)}
tube([[-.75,.28,0,.101,.16],[.75,.28,0,.101,.16]],3,8)
end()
}else{
mat('clay',[.325,.102,.048]);mat('cloth',[.731,.023,.041]);mat('hemp',[.824,.452,.156]);mat('brass',[1,.577,.052])
function cap(y){
part('cloth',O)
function v(i,j){let a=i*PI/12,r=[i%2?.304:.355,.262,.288,i%3?.228:.25,0][j],h=[i%3?.052:0,.142,.217,i%3?.268:.241,.278][j];return [r*cos(a),y+h,r*sin(a)]}
for(let i=0;i<24;i++)for(let j=0;j<4;j++)quad(1,v(i,j),v(i,j+1),v(i+1,j+1),v(i+1,j))
for(let i=0;i<24;i++)tri(1,[0,y+.072,0],v(i,0),v(i+1,0))
end()
part('knot',O)
for(let s of [-1,1]){let path=Array.from({length:49},(_,i)=>{let a=i*PI/24,r=.274+s*.014*cos(a*12);return [r*cos(a),y+.141+s*.018*sin(a*12),r*sin(a),.029]});tube(path,2,5,[0,1,0])}
orb(2,0,y+.14,.29,.076,.056,.051,8,4)
end()}
if(name=='sake_jar'){
part('pot',O)
tube([[0,.044,0,.18],[0,.009,0,.193],[0,0,0,.247],[0,.026,0,.276],[0,.061,0,.268],[0,.078,0,.313],[0,.127,0,.308],[0,.32,0,.455],[0,.525,0,.5],[0,.703,0,.454],[0,.838,0,.312],[0,.867,0,.246],[0,.99,0,.246]],0,20)
end()
cap(.822)
part('bell',O)
tube([[0,.963,.295,.029],[.204,.889,.292,.026],[.292,.807,.346,.024]],2,7)
orb(3,.304,.765,.36,.096,.101,.092,10,6)
tube([[.304,.702,.36,.105],[.304,.733,.36,.084]],3,10)
orb(0,.304,.696,.36,.031,.031,.03,6,4);end()
}else{
cap(0)
for(let i=0;i<6;i++){
part('shard_'+(i+1),O)
let a=[.14,1.21,2.33,3.32,4.19,5.34][i],r=[.76,.78,.65,.79,.611,.715][i],w=[.235,.164,.253,.238,.185,.209][i],h=[.245,.151,.184,.3,.176,.228][i]
function shard(u,y,v){let t=[.92,-.22,1.73,-1.69,.36,2.45][i],p=r+w*(v*cos(t)-u*sin(t)),q=w*(u*cos(t)+v*sin(t));return [p*cos(a)-q*sin(a),y,p*sin(a)+q*cos(a)]}
let A=shard(-1,.016,-.32),B=shard(-.44,.064,.76),C=shard(.67,.102,.88),D=shard(1,.052,-.4),E=shard(.22,h,-.96),F=shard(-.11,.042,0)
let row=[A,B,C,D,E];if(i%2==0){F[1]=.117;B[1]=.018;D[1]=.098}
for(let j=0;j<5;j++){
let a=row[j],b=row[(j+1)%5],down=p=>[p[0],Math.max(0,p[1]-.052),p[2]+.024]
tri(0,a,b,F);tri(0,down(b),down(a),down(F));quad(j==3||j==4||j==1?2:0,a,down(a),down(b),b)}
end()}
}}

let P=g.meshes.flatMap(m=>m.primitives.map(q=>g.accessors[q.attributes.POSITION]))
if(name!='sake_jar'){
let size=name=='war_drum'?[2.2,2.4,1.2]:[2,.30,0]
let lo=O.map((_,i)=>Math.min(...P.map(a=>a.min[i]))),hi=O.map((_,i)=>Math.max(...P.map(a=>a.max[i])))
for(let a of P){let b=g.bufferViews[a.bufferView];a.min.fill(Infinity);a.max.fill(-Infinity);for(let j=b.byteOffset;j<b.byteOffset+b.byteLength;j+=4){let k=(j-b.byteOffset)/4%3,x=bin.readFloatLE(j);x=(x-(k==1?lo[k]:(lo[k]+hi[k])/2))*(size[k]?size[k]/(hi[k]-lo[k]):1);bin.writeFloatLE(x,j);a.min[k]=Math.min(a.min[k],x);a.max[k]=Math.max(a.max[k],x)}}}
g.buffers=[{byteLength:bin.length}]
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
function ints(...nums){return Buffer.from(new Uint32Array(nums).buffer)}
fs.writeFileSync(__dirname+('/prop_'+name+'.glb'),Buffer.concat([ints(0x46546c67,2,json.length+bin.length+28,json.length,0x4e4f534a),json,ints(bin.length,0x004e4942),bin]))






