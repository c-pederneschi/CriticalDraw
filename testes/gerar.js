// Gera o jogo com o Godot instalado neste computador. Uso:
//   node testes/gerar.js Windows build/CriticalDraw.exe
//   node testes/gerar.js Navegador build/web/index.html    (são vários arquivos: abra com testes/servir.js)
// O primeiro nome é o de um modelo em export_presets.cfg. O Godot fica na pasta Godot do usuário,
// ou no caminho da variável GODOT. O trabalho é feito em uma cópia, sem mexer no projeto.
const fs=require('fs'),os=require('os'),path=require('path'),{spawnSync}=require('child_process');
const [,,modelo,saida]=process.argv;
if(!modelo||!saida)throw 'uso: node testes/gerar.js Windows build/CriticalDraw.exe';
const proj=path.join(__dirname,'..');
const godot=process.env.GODOT||path.join(os.homedir(),'Godot','Godot_v4.8-stable_win64_console.exe');
if(!fs.existsSync(godot))throw 'Godot não encontrado em '+godot;
const copia=fs.mkdtempSync(path.join(os.tmpdir(),'criticaldraw-'));
const rodar=(...args)=>{
	const r=spawnSync(godot,['--headless','--path',copia,...args],{encoding:'utf8',timeout:300000});
	const texto=((r.stdout||'')+(r.stderr||'')).replace(/\x1b\[[0-9;]*m/g,'');
	if(r.error||r.status!==0||/^(SCRIPT )?ERROR:/m.test(texto)){console.error(texto);throw r.error||'o Godot falhou, código '+r.status;}
};
try{
	for(const f of ['project.godot','export_presets.cfg','icon.svg','abertura.png','pagina.html','main.tscn','scripts','idiomas'])fs.cpSync(path.join(proj,f),path.join(copia,f),{recursive:true});
	// A página aparece antes do jogo: os textos dela, em todos os idiomas, entram aqui.
	const textos={};
	for(const f of fs.readdirSync(path.join(proj,'idiomas')))if(f.endsWith('.gd')){
		const achados=[...fs.readFileSync(path.join(proj,'idiomas',f),'utf8').matchAll(/"PAGINA_(\w+)": ("(?:[^"\\]|\\.)*")/g)];
		textos[f.slice(0,-3).replace('_','-')]=Object.fromEntries(achados.map(a=>[a[1],JSON.parse(a[2])]));
	}
	const pagina=path.join(copia,'pagina.html');
	fs.writeFileSync(pagina,fs.readFileSync(pagina,'utf8').replace('/*TEXTOS*/{}',()=>JSON.stringify(textos)));
	rodar('--import');
	const pasta=path.join(copia,'pronto'),pronto=path.join(pasta,path.basename(saida));
	fs.mkdirSync(pasta);fs.writeFileSync(path.join(pasta,'.gdignore'),'');
	rodar('--export-release',modelo,pronto);
	if(!fs.existsSync(pronto))throw 'o arquivo não foi criado';
	fs.mkdirSync(path.dirname(saida),{recursive:true});
	let total=0;
	for(const f of fs.readdirSync(pasta))if(f!=='.gdignore'){fs.copyFileSync(path.join(pasta,f),path.join(path.dirname(saida),f));total+=fs.statSync(path.join(pasta,f)).size;}
	console.log('ok',saida,Math.round(total/1048576)+' MB');
}finally{fs.rmSync(copia,{recursive:true,force:true});}
