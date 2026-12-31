// Salva um print PNG de 1280x720 de cada tela do jogo, na pasta prints/. Uso:
//   node testes/exportar_prints.js
// Abre uma janela fora da tela. O trabalho é feito em uma cópia, sem mexer no projeto nem nas suas opções do jogo.
// Tela nova: ponha a foto em exportar_prints.gd e a linha dela na tabela de prints/LEIA-ME.md.
const fs=require('fs'),os=require('os'),path=require('path'),crypto=require('crypto'),{spawnSync}=require('child_process');
const proj=path.join(__dirname,'..'),destino=path.join(proj,'prints');
const godot=process.env.GODOT||path.join(os.homedir(),'Godot','Godot_v4.8-stable_win64_console.exe');
if(!fs.existsSync(godot))throw 'Godot não encontrado em '+godot;
const copia=fs.mkdtempSync(path.join(os.tmpdir(),'criticaldraw-'));
// Com outra pasta de dados, o nome, a conta e as opções de quem joga não entram nas fotos nem mudam.
const dados=path.join(copia,'dados');fs.mkdirSync(dados);
fs.writeFileSync(path.join(dados,'.gdignore'),'');
const rodar=(limite,...args)=>spawnSync(godot,['--path',copia,...args],{encoding:'utf8',timeout:limite,env:{...process.env,APPDATA:dados,LOCALAPPDATA:dados}});
try{
	for(const f of ['project.godot','icon.svg','abertura.png','main.tscn','scripts','idiomas','testes'])fs.cpSync(path.join(proj,f),path.join(copia,f),{recursive:true});
	rodar(180000,'--headless','--import');
	const pronto=path.join(copia,'pronto');fs.mkdirSync(pronto);
	// O tempo anda sempre 1/60 de segundo por quadro: as animações param no mesmo ponto em qualquer computador.
	// O endereço das salas é inválido de propósito: nada aqui usa a internet.
	const r=rodar(300000,'--position','4000,100','--resolution','1280x720','--fixed-fps','60','--disable-vsync','--audio-driver','Dummy','testes/exportar_prints.tscn','--','destino='+pronto,'servidor=ws://127.0.0.1:1/sala');
	const texto=(r.stdout||'')+(r.stderr||'');
	if(!texto.includes('EXPORTADO')||/SCRIPT ERROR|FALHOU/.test(texto))throw new Error('o Godot não terminou bem:\n'+texto);
	const feitas=fs.readdirSync(pronto).filter(f=>f.endsWith('.png')).sort();
	const lista=[...fs.readFileSync(path.join(destino,'LEIA-ME.md'),'utf8').matchAll(/^\| `([^`]+\.png)`/gm)].map(m=>m[1]);
	const problemas=[];
	for(const f of lista)if(!feitas.includes(f))problemas.push('falta a imagem '+f);
	for(const f of feitas)if(!lista.includes(f))problemas.push('falta no LEIA-ME.md: '+f);
	const vistas={};
	for(const f of feitas){
		const b=fs.readFileSync(path.join(pronto,f)),marca=crypto.createHash('md5').update(b).digest('hex');
		if(b.readUInt32BE(16)!==1280||b.readUInt32BE(20)!==720)problemas.push(f+' não tem 1280x720');
		if(vistas[marca])problemas.push(f+' é igual a '+vistas[marca]);
		vistas[marca]=f;
	}
	if(!feitas.length||problemas.length)throw new Error(problemas.join('\n')||'nenhuma imagem');
	for(const f of feitas)fs.copyFileSync(path.join(pronto,f),path.join(destino,f));
	const sobras=fs.readdirSync(destino).filter(f=>f.endsWith('.png')&&!feitas.includes(f));
	if(sobras.length)console.log('não são mais usadas (não apaguei):',sobras.join(', '));
	console.log('ok',feitas.length,'imagens em prints');
}catch(e){
	console.error(e.message||e);
	process.exitCode=1;
}finally{fs.rmSync(copia,{recursive:true,force:true});}
