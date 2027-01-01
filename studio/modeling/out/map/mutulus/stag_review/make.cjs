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
if(name=='moon'){
mat('glow_moon',[.605,.74,.91],[.36,.43,.58]);mat('eclipse',[.006,.011,.046]);mat('bark',[.235,.106,.048]);mat('leaves',[.38,.66,.12])
function V(x,y,z){return [x,(y+z)/sqrt(2),(z-y)/sqrt(2)]}
function pt(a,r,h){return V(cos(a)*r,sin(a)*r,h)}
part('glow_moon',O)
for(let j=0;j<48;j++){let a=j*PI/24,b=a+PI/24;tri(0,V(0,0,.041),pt(a,.552,.023),pt(b,.552,.023));quad(0,pt(a,.552,.023),pt(a,.594,0),pt(b,.594,0),pt(b,.552,.023));tri(0,V(0,0,-.065),pt(b,.594,0),pt(a,.594,0))}
end()
part('shade',O)
function mask(i,s){let a=(i/40-.5)*PI,y=.591*sin(a),x=.591*cos(a);return V(s?x:Math.min(x,Math.max(-x,.26-sqrt(.62**2-y*y))),y,.063)}
for(let i=0;i<40;i++)quad(1,mask(i,0),mask(i,1),mask(i+1,1),mask(i+1,0))
end()
part('wreath',O)
for(let t of [0,PI]){let path=Array.from({length:49},(_,i)=>{let a=i*PI/24;return [...pt(a,.609+.035*cos(6*a+t),.062+.052*sin(6*a+t)),t?.041:.056]});tube(path,2,6,[0,1,1])}
for(let a of [.35,.76,2.17,2.52,3.71,4.03,5.27,5.59]){
tube([[...pt(a-.12,.603,.082),.011],[...pt(a,.62,.134),.059],[...pt(a+.17,.66,.136),.003]],3,5,[0,1,1])}
end()
}else{
mat('ivory',[.82,.681,.463]);mat('glow_tip',[.4,.75,.069],[.15,.37,.013]);mat('loam',[.145,.066,.044]);mat('moss',[.16,.4,.075])
let k='abc'.indexOf(name.at(-1))
part('earth',O)
for(let i=0;i<7;i++){
let a=i*2*PI/7+.28*k,b=a+.815
function p(u,r,y){return [r*cos(u),y,r*sin(u)]}
let H=.125+.042*sin(i*5+k),r=.307+.035*cos(i*3+k)
let A=p(a,.073,.054),B=p(b,.073,.054),C=p(b,r,0),D=p(a,r,0),E=p(a,.217,H),F=p(b,.217,H*.82)
quad(2,A,B,F,E);quad(2,E,F,C,D);quad(2,A,E,D,p(a,.073,0));quad(2,B,p(b,.073,0),C,F)
if(i%3!=1)orb(3,...p((a+b)/2,.2,H),.097,.065,.098,6,4)}
end()
let paths=[
[[[0,.04,0,.153],[.036,.5,.024,.135],[-.156,.94,-.02,.103],[-.166,1.21,-.05,.088],[-.29,1.5,-.065,.061],[-.31,1.69,-.072,.004]],
[[.025,.46,.02,.105],[.24,.68,.04,.082],[.284,.92,.018,.059],[.323,1.095,-.036,.003]],
[[-.16,1.13,-.045,.084],[.055,1.28,.075,.063],[.137,1.518,.158,.004]]],
[[[0,.035,0,.155],[-.08,.57,.083,.129],[.16,1.06,.075,.112],[.16,1.422,.024,.086],[.32,1.74,.055,.056],[.304,1.945,.03,.003]],
[[-.064,.56,.066,.103],[-.242,.71,.04,.082],[-.255,.99,.01,.055],[-.316,1.114,-.009,.004]],
[[.165,1.21,.068,.092],[-.094,1.38,.02,.078],[-.164,1.604,-.125,.059],[-.17,1.78,-.244,.003]],
[[.12,.99,.075,.075],[.295,1.03,.15,.06],[.355,1.295,.18,.004]]],
[[[0,.04,0,.16],[-.052,.44,-.108,.141],[.07,.96,-.22,.117],[-.009,1.43,-.085,.089],[-.02,1.88,-.122,.068],[.045,2.08,-.157,.003]],
[[.006,.72,-.17,.091],[-.26,.984,-.126,.074],[-.293,1.273,-.124,.051],[-.338,1.46,-.18,.003]],
[[.025,1.207,-.134,.091],[.254,1.427,.056,.078],[.301,1.6,.083,.057],[.307,1.812,.111,.004]],
[[-.014,1.62,-.04,.075],[-.248,1.755,-.235,.058],[-.305,1.951,-.231,.003]]]
][k]
part('crown',O)
for(let q of paths)tube(q.slice(0,-1),0,8)
end()
part('glow_tip',O)
for(let q of paths){let a=q.at(-2),b=q.at(-1);tube([a.map((v,i)=>i==3?v*1.05:v*.87+.13*q.at(-3)[i]),a.map((v,i)=>i==3?v*.9:v*.66+.34*b[i]),b],1,7)}
end()}
let P=g.meshes.flatMap(m=>m.primitives.map(q=>g.accessors[q.attributes.POSITION]))
if(name!='moon'){
let size=[.7,[1.69,1.94,2.08]['abc'.indexOf(name.at(-1))],0]
let lo=O.map((_,i)=>Math.min(...P.map(a=>a.min[i]))),hi=O.map((_,i)=>Math.max(...P.map(a=>a.max[i])))
for(let a of P){let b=g.bufferViews[a.bufferView];a.min.fill(Infinity);a.max.fill(-Infinity);for(let j=b.byteOffset;j<b.byteOffset+b.byteLength;j+=4){let k=(j-b.byteOffset)/4%3,x=bin.readFloatLE(j);x=(x-(k==1?lo[k]:(lo[k]+hi[k])/2))*(size[k]?size[k]/(hi[k]-lo[k]):1);bin.writeFloatLE(x,j);a.min[k]=Math.min(a.min[k],x);a.max[k]=Math.max(a.max[k],x)}}}
g.buffers=[{byteLength:bin.length}]
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
function ints(...nums){return Buffer.from(new Uint32Array(nums).buffer)}
fs.writeFileSync(__dirname+('/prop_'+name+'.glb'),Buffer.concat([ints(0x46546c67,2,json.length+bin.length+28,json.length,0x4e4f534a),json,ints(bin.length,0x004e4942),bin]))






