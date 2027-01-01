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
function blend(index,alpha){let a=g.materials[index];a.alphaMode='BLEND';a.pbrMetallicRoughness.baseColorFactor[3]=alpha}
if(name=='air_bubble'){
mat('water',[.47,.91,1]);blend(0,.09);g.materials[0].doubleSided=false
mat('glow_glint',[1,1,1],[.85,.9,1]);mat('foam',[.54,.96,1]);blend(2,.85)
mat('film',[.3,.95,1]);blend(3,.46)
part('membrane',O);orb(0,0,1,0,1,1,1,24,14);end()
function view(x,y,z){return [x,1+(y+z)/sqrt(2),(z-y)/sqrt(2)]}
function cir(a,r){return view(r*cos(a),r*sin(a),sqrt(Math.max(0,1-r*r)))}
part('film',O)
for(let i=0;i<48;i++){let a=i*PI/24,b=a+PI/24;quad(3,cir(a,.977),cir(a,1),cir(b,1),cir(b,.977))}
end()
part('glow_glint',O)
for(let [a,b,w] of [[1.91,2.58,.083],[2.69,2.88,.057]]){
let pt=(j,s)=>cir(a+(b-a)*j/10,.813+s*w*Math.sqrt(Math.max(0,1-(.2*j-1)**2)))
for(let j=0;j<10;j++)quad(1,pt(j,-1),pt(j,1),pt(j+1,1),pt(j+1,-1))}
end()
part('bubbles',O)
for(let [a,r] of [[.04,.078],[.26,.043],[.51,.068],[1.98,.059],[2.22,.099],[2.5,.048],[3.4,.065],[5.4,.088]]){let x=.69*cos(a),z=.69*sin(a);orb(2,x,.405,z,r,r,r,7,4);orb(1,x-r*.36,.405+r*.77,z+r*.34,r*.32,r*.32,r*.32,4,2)}
end()
}else if(name=='air_vent'){
mat('coral',[.72,.214,.15]);mat('nacre',[1,.69,.415]);mat('flute',[.92,.393,.218]);mat('glow_pearl',[.31,1,1],[.08,.55,.64])
part('shell',O)
for(let side of [-1,1]){
function pt(i,j){
let a=(i/24-.5)*2.78,t=j/6,r=t*(.515-(i%4==0?.043:0)),h=(i%4==2?.041:i%2?.024:0)*t
return [sin(a)*r,.067+(side<0?.241:.06)*t-.059*sin(t*PI)+h,side*cos(a)*r*(side<0?.82:1)-.038]}
for(let i=0;i<24;i++)for(let j=0;j<6;j++){
let q=[pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)],m=j==5?1:i%4==1||i%4==2?2:0
quad(m,...(side<0?q.reverse():q))
if(j==5){let a=pt(i,6),b=pt(i+1,6);quad(0,a,b,[b[0],b[1]-.042,b[2]],[a[0],a[1]-.042,a[2]])}}}
orb(0,0,.059,0,.259,.059,.186,12,6);end()
part('glow_pearl',O);orb(3,0,.205,.046,.145,.145,.145,16,10);end()
}else{
mat('vermilion',[.495,.063,.054]);mat('apricot',[1,.415,.21]);mat('gold',[1,.56,.095]);mat('ridge',[.867,.181,.112])
for(let m of g.materials)m.doubleSided=false;part('wrist',O)
tube([[-.30,0,0,.358,.39],[-.3,.13,0,.38,.43],[-.38,.61,0,.32,.355],[-.39,1.17,0,.48,.48]],0,12)
tube([[-.36,.39,0,.36,.39],[-.36,.44,0,.488,.515],[-.36,.66,0,.488,.515],[-.36,.74,0,.375,.415]],2,12)
end()
part('pincer',O)
orb(0,-.32,1.49,0,.68,.744,.70,16,10)
tube([[-.34,1.41,0,.45,.55],[.12,1.15,.06,.362,.49],[.55,1.02,.115,.267,.376],[.812,1.12,.135,.18,.245],[.936,1.279,.14,.103,.131],[.947,1.51,.125,.005,.008]], [0,0,0,3,1],10)
tube([[-.38,1.82,0,.389,.52],[.028,2.165,-.06,.393,.506],[.44,2.242,-.14,.308,.41],[.828,2.11,-.18,.214,.267],[.962,1.935,-.16,.122,.159],[.946,1.69,-.14,.005,.008]], [3,1,1,1,1],10)
end()}
let P=g.meshes.flatMap(m=>m.primitives.map(q=>g.accessors[q.attributes.POSITION]))
if(name!='air_bubble'){
let size=name=='air_vent'?[1,.35,0]:[2,2.6,1.4]
let lo=O.map((_,i)=>Math.min(...P.map(a=>a.min[i]))),hi=O.map((_,i)=>Math.max(...P.map(a=>a.max[i])))
for(let a of P){let b=g.bufferViews[a.bufferView];a.min.fill(Infinity);a.max.fill(-Infinity);for(let j=b.byteOffset;j<b.byteOffset+b.byteLength;j+=4){let k=(j-b.byteOffset)/4%3,x=bin.readFloatLE(j);x=(x-(k==1?lo[k]:(lo[k]+hi[k])/2))*(size[k]?size[k]/(hi[k]-lo[k]):1);bin.writeFloatLE(x,j);a.min[k]=Math.min(a.min[k],x);a.max[k]=Math.max(a.max[k],x)}}}
g.buffers=[{byteLength:bin.length}]
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
function ints(...nums){return Buffer.from(new Uint32Array(nums).buffer)}
fs.writeFileSync(__dirname+('/prop_'+name+'.glb'),Buffer.concat([ints(0x46546c67,2,json.length+bin.length+28,json.length,0x4e4f534a),json,ints(bin.length,0x004e4942),bin]))



