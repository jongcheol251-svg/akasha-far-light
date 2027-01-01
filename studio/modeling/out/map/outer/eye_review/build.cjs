const fs=require('fs'),{sin,cos,PI,sqrt}=Math,rev=+process.argv[2]
let g={asset:{version:'2.0'},scene:0,scenes:[{nodes:[]}],nodes:[],meshes:[],accessors:[],bufferViews:[],materials:[]},bin=Buffer.alloc(0)
function mat(name,col,em=[0,0,0]){g.materials.push({name,doubleSided:true,pbrMetallicRoughness:{baseColorFactor:[...col,1],roughnessFactor:.84,metallicFactor:0},emissiveFactor:em})}
mat('midnight',[.011,.008,.042]);mat('fold',[.054,.048,.139]);mat('glow_ivory',[.79,.72,.94],[.21,.18,.32]);mat('glow_iris',[.29,.068,.59],[.17,.024,.37])
let groups,offset
function part(name,translation){offset=translation;groups=[[],[],[],[]];g.scenes[0].nodes.push(g.nodes.length);g.nodes.push({name,mesh:g.meshes.length,translation});g.meshes.push({name,primitives:[]})}
function acc(v){let b=Buffer.from(new Float32Array(v).buffer),min=[Infinity,Infinity,Infinity],max=min.map(x=>-x);v.forEach((x,i)=>{min[i%3]=Math.min(min[i%3],x);max[i%3]=Math.max(max[i%3],x)});g.bufferViews.push({buffer:0,byteOffset:bin.length,byteLength:b.length});bin=Buffer.concat([bin,b]);return g.accessors.push({bufferView:g.bufferViews.length-1,componentType:5126,count:v.length/3,type:'VEC3',min,max})-1}
function end(){groups.forEach((arr,material)=>{if(arr.length)g.meshes.at(-1).primitives.push({material,attributes:{POSITION:acc(arr.flatMap(t=>t[0])),NORMAL:acc(arr.flatMap(t=>t[1]))}})})}
function tri(m,a,b,c){let u=b.map((x,i)=>x-a[i]),v=c.map((x,i)=>x-a[i]),n=u.map((_,i)=>u[(i+1)%3]*v[(i+2)%3]-u[(i+2)%3]*v[(i+1)%3]),h=Math.hypot(...n);if(h<1e-8)return;for(let pt of [a,b,c])groups[m].push([pt.map((x,i)=>x-offset[i]-(offset[2]&&i===2?.46*pt[1]**2:0)),n.map(x=>x/h)])}
function quad(m,a,b,c,d){tri(m,a,b,c);tri(m,a,c,d)}
function orb(m,x,y,z,w,h,t,N=12,K=8,p=1){function pt(i,j){let a=i*2*PI/N,b=j*PI/K,r=sin(b)**p;return [x+w*r*cos(a),y+h*cos(b),z+t*r*sin(a)]}for(let i=0;i<N;i++)for(let j=0;j<K;j++)quad(m,pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1))}
let N=16,K=11
function shell(side){let pt=(i,j)=>{let a=(i/N-.5)*PI,b=(j==0?0:j==1?.075:(j-1)*PI/(K-1)),R=cos(a)**1.5;return [(Math.abs(side)==1?1.5:1.42)*sin(a),side*(side===1||side===-1?1:.89)*R*sin(b)-(Math.abs(side)==1?.10*R*cos(b)**4:0),R*(side===1||side===-1?.72:.46)*cos(b)]}
for(let i=0;i<N;i++)for(let j=0;j<K;j++){let m=Math.abs(side)<1?2:(j==1||j==K-1?1:0),pts=[pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)];quad(m,...(side>0?pts:pts.reverse()))}}
part('ball',[0,0,0]);shell(.99);shell(-.99);end()
part('pupil',[0,.12,.38]);orb(3,0,.12,.44,.43,.68,.11,16,10,1.38);orb(0,0,.12,.53,.17,.54,.069,12,8,1.5);orb(2,-.15,.37,.598,.085,.085,.024,8,4);end()
for(let side of [1,-1]){part(side>0?'lid_up':'lid_down',[0,side*.34,0]);shell(side)
for(let [x,b] of (side>0?[[-.74,.7],[.45,.97],[.93,.52]]:[[-.48,.5],[.66,.51]])){
let R=(1-(x/1.5)**2)**.75
orb(2,x,side*R*sin(b)-.10*R*cos(b)**4,.72*R*cos(b),.055,.045,.041,6,4)}
end()}
g.buffers=[{byteLength:bin.length}]
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
function ints(...nums){return Buffer.from(new Uint32Array(nums).buffer)}
fs.writeFileSync(__dirname+'/prop_void_eye.glb',Buffer.concat([ints(0x46546c67,2,json.length+bin.length+28,json.length,0x4e4f534a),json,ints(bin.length,0x004e4942),bin]))




