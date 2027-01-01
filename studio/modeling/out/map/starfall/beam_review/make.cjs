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
mat('iron',[.055,.068,.123]);mat('ceramic',[.9,.829,.61]);mat('gold',[1,.56,.056]);mat('glow_core',[.012,.42,.95],[.015,.38,.74])
part('base',O)
tube([[0,.045,0,.236],[0,.152,0,.236],[0,.219,0,.175],[0,.274,0,.242],[0,.351,0,.202]],[0,0,2,0],8)
for(let i=0;i<3;i++){
let a=2*PI*i/3+PI/2
function R(r,h,w,t){return [r*cos(a),h,r*sin(a),w,t]}
tube([R(.133,.19,.086,.106),R(.343,.141,.105,.133),R(.487,.091,.083,.113),R(.557,.061,.061,.094)],[0,1,0],6,[sin(a),0,-cos(a)])
tube([R(.139,.279,.047,.064),R(.19,.438,.038,.058),R(.186,.488,.005,.009)],2,5,[sin(a),0,-cos(a)])
tube([R(.222,.266,.036,.077),R(.322,.246,.041,.085),R(.419,.185,.019,.042)],2,5,[sin(a),0,-cos(a)])
}
end()
part('glow_core',O)
tube([[0,.258,0,.084],[0,.434,0,.181],[0,.611,0,.181],[0,.91,0,.001]],3,6)
end()
let P=g.meshes.flatMap(m=>m.primitives.map(q=>g.accessors[q.attributes.POSITION]))
if(true){
let size=[1,.9,0]
let lo=O.map((_,i)=>Math.min(...P.map(a=>a.min[i]))),hi=O.map((_,i)=>Math.max(...P.map(a=>a.max[i])))
for(let a of P){let b=g.bufferViews[a.bufferView];a.min.fill(Infinity);a.max.fill(-Infinity);for(let j=b.byteOffset;j<b.byteOffset+b.byteLength;j+=4){let k=(j-b.byteOffset)/4%3,x=bin.readFloatLE(j);x=(x-(k==1?lo[k]:k==2?0:(lo[k]+hi[k])/2))*(size[k]?size[k]/(hi[k]-lo[k]):1);bin.writeFloatLE(x,j);a.min[k]=Math.min(a.min[k],x);a.max[k]=Math.max(a.max[k],x)}}}
g.buffers=[{byteLength:bin.length}]
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
function ints(...nums){return Buffer.from(new Uint32Array(nums).buffer)}
fs.writeFileSync(__dirname+('/prop_'+name+'.glb'),Buffer.concat([ints(0x46546c67,2,json.length+bin.length+28,json.length,0x4e4f534a),json,ints(bin.length,0x004e4942),bin]))






