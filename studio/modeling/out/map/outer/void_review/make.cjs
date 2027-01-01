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
if(process.argv[2]=='hole'){
mat('abyss',[.0006,.0003,.002]);g.materials[0].pbrMetallicRoughness.metallicFactor=1
mat('nightstone',[.093,.073,.215]);mat('stardust',[.48,.46,.73]);mat('glow_rim',[1,.79,.43],[1,.78,.4])
part('core',O);orb(0,0,0,0,.94,.94,.94,24,14);end()
part('glow_rim',O)
function rim(a,r,h){return [r*cos(a),(r*sin(a)+h)/sqrt(2),(-r*sin(a)+h)/sqrt(2)]}
for(let j=0;j<40;j++){let a=j*PI/20,b=a+PI/20
quad(3,rim(a,.89,.325),rim(a,.989,.02),rim(b,.989,.02),rim(b,.89,.325))}
end()
for(let k=0;k<2;k++){
part('hoop_'+(k+1),O)
let beta=k?.20:-.29,gamma=k?-.22:.24
function point(a,r,h){let x=r*cos(a),z=r*sin(a),y=h*cos(beta)-z*sin(beta);return [x*cos(gamma)-y*sin(gamma),x*sin(gamma)+y*cos(gamma),z*cos(beta)+h*sin(beta)]}
let count=k?12:9
for(let i=0;i<count;i++){
let a=(i+.17*k)*2*PI/count,b=(i+[.95,.71,.89,.93][i%4]+.17*k)*2*PI/count,r=k?1.535:1.195,w=[.164,.125,.155][i%3]
let path=[0,.24,.69,1].map((f,j)=>[...point(a+(b-a)*f,r+.035*sin(i*3+f*3),.034*cos(i*4)),w*[.08,.91,.71,.32][j],w*[.07,.58,.53,.23][j]])
tube(path,i%3==1?[2,2,1]:[2,1,1],5,[0,1,0])
if(i%2==0) {let p=point(b+.026,r-.07,.09);orb(2,...p,.058,.096,.056,4,2)}else if(i%4==1){let p=point(b+.018,r-.065,-.04);orb(2,...p,.11,.042,.04,4,2);orb(2,...p,.04,.147,.042,4,2)}}
end()}
}else{
mat('void_hide',[.132,.114,.30]);mat('ivory',[1,.827,.637]);mat('night',[.012,.009,.047]);mat('glow_split',[.44,.31,.85],[.245,.153,.56])
part('rift',O)
let crack=[[-.47,0,-.15,0],[-.66,.43,-.1,.1],[-.48,.79,-.1,.14],[-.63,1.39,-.06,.19],[-.47,2.06,-.08,.14],[-.63,2.31,-.12,.09],[-.35,2.8,-.17,0]]
tube(crack,2,6);tube([[-.61,2.26,-.11,.046],[-.78,2.42,-.12,.032],[-.74,2.65,-.12,0]],3,5);tube([[-.64,.43,-.04,.043],[-.32,.28,.01,.026],[-.37,.12,.035,0]],3,5)
tube(crack.map(([x,y,z,r])=>[x-r*.87,y,z+.12,r*.38,r*.41]),3,5)
end()
part('palm',O)
tube([[.90,1.08,-.22,0],[.76,1.17,-.16,.37,.24],[.38,1.38,-.1,.62,.34],[.06,1.47,-.08,.66,.33],[-.26,1.52,-.1,.54,.22],[-.42,1.5,-.12,.18,.13]],0,8)
end()
for(let j=0;j<3;j++){
part('finger_'+(j+1),O)
let y=1.17+.42*j,t=(j-1)*.071,x=j==1?-.89:-.815
tube([[.04,y,-.09,.192],[-.35,y+t,-.21,.194],[x+.18,y+t,-.29,.179],[x+.13,y+t,-.04,.152],[x+.16,y+t,.14,.134],[x+.33,y+t-.046,.33,.112],[x+.51,y+t-.13,.40,.009]], [0,0,0,1,1,1],8,[0,1,0]);end()}
part('thumb',O)
tube([[.56,1.11,.04,.235],[.38,1.08,.41,.237],[.16,1.15,.55,.201],[.02,1.33,.60,.167],[-.12,1.52,.58,.126],[-.27,1.64,.45,.012]],[0,0,0,1,1],8,[0,0,1]);end()
}

let P=g.meshes.flatMap(m=>m.primitives.map(q=>g.accessors[q.attributes.POSITION]));let lo=Math.min(...P.map(a=>a.min[0])),hi=Math.max(...P.map(a=>a.max[0])),rad=0;for(let a of P){let b=g.bufferViews[a.bufferView];for(let j=b.byteOffset;j<b.byteOffset+b.byteLength;j+=12)rad=Math.max(rad,Math.hypot(...[0,4,8].map(k=>bin.readFloatLE(j+k))))}for(let a of P){let b=g.bufferViews[a.bufferView];a.min.fill(Infinity);a.max.fill(-Infinity);for(let j=b.byteOffset;j<b.byteOffset+b.byteLength;j+=4){let k=(j-b.byteOffset)/4%3,x=bin.readFloatLE(j);if(process.argv[2]=="hole")x*=1.7/rad;else if(k==0)x=(x-(lo+hi)/2)*1.8/(hi-lo);bin.writeFloatLE(x,j);a.min[k]=Math.min(a.min[k],x);a.max[k]=Math.max(a.max[k],x)}};g.buffers=[{byteLength:bin.length}]
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
function ints(...nums){return Buffer.from(new Uint32Array(nums).buffer)}
fs.writeFileSync(__dirname+(process.argv[2]=='hole'?'/prop_black_hole.glb':'/prop_void_hand.glb'),Buffer.concat([ints(0x46546c67,2,json.length+bin.length+28,json.length,0x4e4f534a),json,ints(bin.length,0x004e4942),bin]))







