// Salva em PNG tudo o que o jogo desenha, na pasta desenhos/modelos. Uso:
//   node testes/exportar_desenhos.js
// Abre uma janela por meio minuto. O trabalho é feito em uma cópia, sem mexer no projeto.
const fs=require('fs'),os=require('os'),path=require('path'),{spawnSync}=require('child_process');
const proj=path.join(__dirname,'..'),destino=path.join(proj,'desenhos','modelos');
const godot=process.env.GODOT||path.join(os.homedir(),'Godot','Godot_v4.8-stable_win64_console.exe');
if(!fs.existsSync(godot))throw 'Godot não encontrado em '+godot;
const copia=fs.mkdtempSync(path.join(os.tmpdir(),'criticaldraw-'));
const rodar=(...args)=>spawnSync(godot,['--path',copia,...args],{encoding:'utf8',timeout:180000});
try{
	for(const f of ['project.godot','icon.svg','abertura.png','main.tscn','scripts','idiomas','testes'])fs.cpSync(path.join(proj,f),path.join(copia,f),{recursive:true});
	rodar('--headless','--import');
	const pronto=path.join(copia,'pronto');fs.mkdirSync(pronto);
	const r=rodar('--resolution','1280x720','testes/exportar_desenhos.tscn','--','destino='+pronto);
	const texto=(r.stdout||'')+(r.stderr||'');
	if(!texto.includes('EXPORTADO')||/SCRIPT ERROR/.test(texto))throw texto;
	fs.cpSync(pronto,destino,{recursive:true});
	console.log('ok',fs.readdirSync(pronto,{recursive:true}).filter(f=>f.endsWith('.png')).length,'imagens em',path.relative(proj,destino));
}finally{fs.rmSync(copia,{recursive:true,force:true});}
