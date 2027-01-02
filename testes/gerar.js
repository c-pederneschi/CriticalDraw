// Gera o jogo com o Godot instalado neste computador. Uso:
//   node testes/gerar.js Windows build/CriticalDraw.exe
//   node testes/gerar.js Navegador build/web/index.html    (são vários arquivos: abra com servidor/servidor.js)
// O primeiro nome é o de um modelo em export_presets.cfg. O Godot fica na pasta Godot do usuário,
// ou no caminho da variável GODOT. O trabalho é feito em uma cópia, sem mexer no projeto.
const fs=require('fs'),os=require('os'),path=require('path'),{spawnSync}=require('child_process');
const [,,modelo,saida]=process.argv;
if(!modelo||!saida)throw 'uso: node testes/gerar.js Windows build/CriticalDraw.exe';
const proj=path.join(__dirname,'..');
const VERSAO=fs.readFileSync(path.join(proj,'project.godot'),'utf8').match(/^config\/version="(.+)"/m)[1];
const CONTATO=''; // o e-mail público da página de privacidade. Vazio: a página avisa que ele vem depois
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
	const textos={},paginas={};
	for(const f of fs.readdirSync(path.join(proj,'idiomas')))if(f.endsWith('.gd')){
		const achados=[...fs.readFileSync(path.join(proj,'idiomas',f),'utf8').matchAll(/"PAGINA_(\w+)": ("(?:[^"\\]|\\.)*")/g)];
		const fonte=fs.readFileSync(path.join(proj,'idiomas',f),'utf8');
		paginas[f.slice(0,-3).replace('_','-')]={nome:fonte.match(/const NOME\s*:?=\s*"(.*?)"/)[1],...Object.fromEntries([...fonte.matchAll(/"PRIVACIDADE_(\w+)": ("(?:[^"\\]|\\.)*")/g)].map(a=>[a[1],JSON.parse(a[2])]))};
		const l=f.slice(0,-3).replace('_','-'),sobre=fonte.match(/^\t"SOBRE": ("(?:[^"\\]|\\.)*")/m);
		textos[l]=Object.fromEntries(achados.map(a=>[a[1],JSON.parse(a[2])]));
		if(sobre)textos[l].SOBRE=JSON.parse(sobre[1]).replace('{versao}',VERSAO); // a marca e a versão
	}
	const pagina=path.join(copia,'pagina.html');
	fs.writeFileSync(pagina,fs.readFileSync(pagina,'utf8').replace('/*TEXTOS*/{}',()=>JSON.stringify(textos)).replace('/*VERSAO*/',VERSAO));
	rodar('--import');
	const pasta=path.join(copia,'pronto'),pronto=path.join(pasta,path.basename(saida));
	fs.mkdirSync(pasta);fs.writeFileSync(path.join(pasta,'.gdignore'),'');
	// O modelo de diagnóstico tem o mesmo tamanho. O comum ignora calado os erros de programa, e scripts/erros.gd não saberia deles.
	rodar('--export-debug',modelo,pronto);
	if(!fs.existsSync(pronto))throw 'o arquivo não foi criado';
	fs.mkdirSync(path.dirname(saida),{recursive:true});
	let total=0;
	for(const f of fs.readdirSync(pasta))if(f!=='.gdignore'){fs.copyFileSync(path.join(pasta,f),path.join(path.dirname(saida),f));total+=fs.statSync(path.join(pasta,f)).size;}
	if(modelo==='Navegador'){
		for(const f of fs.readdirSync(path.join(proj,'leitor')))fs.copyFileSync(path.join(proj,'leitor',f),path.join(path.dirname(saida),f)); // o leitor de QR Code
		const limpo=t=>t.replace(/&/g,'&amp;').replace(/</g,'&lt;'),linguas=Object.keys(paginas).sort((a,b)=>(b==='pt')-(a==='pt')||(a<b?-1:1));
		const contato=CONTATO.includes('@')?`<a href="mailto:${CONTATO}">${CONTATO}</a>`:CONTATO;
		const artigos=linguas.filter(l=>paginas[l].TITULO).map(l=>{
			const t=paginas[l];
			return `<article id="${l}" lang="${l}">\n<h1>${limpo(t.TITULO)}</h1>\n<p>${limpo(t.DATA)}</p>\n<p>${limpo(t.RESUMO)}</p>\n`+Object.keys(t).filter(c=>c+'_TEXTO' in t).map(c=>`<h2>${limpo(t[c])}</h2>\n<p>${limpo(t[c+'_TEXTO']).replace('{contato}',()=>contato||limpo(t.SEM_CONTATO))}</p>`).join('\n')+`\n<p class="sobre">${limpo((textos[l].SOBRE||textos.pt.SOBRE))}</p>\n</article>`;
		}).join('\n');
		const elos=linguas.filter(l=>paginas[l].TITULO).map(l=>`<a href="#${l}" hreflang="${l}" lang="${l}">${limpo(paginas[l].nome)}</a>`).join('');
		fs.writeFileSync(path.join(path.dirname(saida),'privacidade.html'),fs.readFileSync(path.join(proj,'privacidade.html'),'utf8').replace('<!--IDIOMAS-->',()=>elos).replace('<!--TEXTOS-->',()=>artigos));
	}
	console.log('ok',saida,Math.round(total/1048576)+' MB');
}finally{fs.rmSync(copia,{recursive:true,force:true});}
