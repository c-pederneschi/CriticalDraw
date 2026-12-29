// Testes do multijogador, com um servidor só para eles. Uso:
//   node testes/rede.js [pasta do projeto já importada pelo Godot]
// Outra cena também pode usar o servidor: node testes/rede.js pasta testes/teste_menu.tscn
const {spawn}=require('child_process'),fs=require('fs'),os=require('os'),path=require('path');
const [,,pasta=path.join(__dirname,'..'),cena='testes/teste_rede.tscn',...mais]=process.argv;
const godot=process.env.GODOT||path.join(os.homedir(),'Godot','Godot_v4.8-stable_win64_console.exe');
const porta=8100+process.pid%800;
const contas=path.join(os.tmpdir(),'criticaldraw-contas-'+process.pid+'.json');
const s=spawn(process.execPath,[path.join(__dirname,'..','servidor','servidor.js')],{env:{...process.env,PORT:porta,ESPERA:3,CONTAS:contas},stdio:['ignore','pipe','inherit']});
s.stdout.once('data',()=>{
	const g=spawn(godot,[...(cena.includes('teste_rede')?['--headless']:[]),'--path',pasta,...mais,cena,'--','servidor=ws://127.0.0.1:'+porta+'/sala'],{stdio:'inherit'});
	const limite=setTimeout(()=>g.kill(),100000);
	g.on('close',codigo=>{clearTimeout(limite);s.kill();fs.rmSync(contas,{force:true});process.exit(codigo||0);});
});
