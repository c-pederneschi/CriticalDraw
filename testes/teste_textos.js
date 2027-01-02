// Todo texto do jogo precisa de uma entrada em cada arquivo de idiomas/. Uso: node testes/teste_textos.js
// Confere se os idiomas têm as mesmas chaves, se toda chave usada existe e se não há texto solto no código.
const fs=require('fs'),path=require('path'),proj=path.join(__dirname,'..'),ler=f=>fs.readFileSync(path.join(proj,f),'utf8');
let certos=0,falhas=0;const conferir=(ok,nome)=>{if(ok)certos++;else{falhas++;console.log('FALHOU: '+nome);}};
const idiomas={};
for(const f of fs.readdirSync(path.join(proj,'idiomas')).filter(f=>f.endsWith('.gd'))){
	const t=idiomas[f.slice(0,-3)]={};
	for(const m of ler('idiomas/'+f).matchAll(/^\t"([^"]+)": ("(?:[^"\\]|\\.)*")/gm)){conferir(!(m[1] in t),f+': chave repetida '+m[1]);t[m[1]]=JSON.parse(m[2]);}
}
const pt=idiomas.pt,campos=t=>(t.match(/\{\w+\}/g)||[]).sort().join();
for(const [l,t] of Object.entries(idiomas)){
	for(const c in pt)conferir(c in t&&t[c].trim()!==''&&campos(t[c])===campos(pt[c]),`${l}: ${c} falta, está vazia ou tem campos diferentes`);
	for(const c in t)conferir(c in pt,`${l}: ${c} não existe em português`);
}
const existe=(c,onde)=>conferir(c in pt,`${onde}: falta a chave ${c}`);

// Nomes de peças da tela e respostas do servidor parecem chaves, mas nunca aparecem escritos.
const INTERNOS=new Set(['SETA_MENOS','SETA_MAIS','SALA_MENOS','SALA_MAIS','JANELA_MENOS','JANELA_MAIS','CUSTO_SALA','NOME_RUIM','NOME_USADO','NAO_ACHEI','MAIS_DOIS']);
// Nomes próprios, exemplos de código e identificação dos avisos. O resto precisa estar em idiomas/.
const LIVRES=new Set(['CriticalDraw','LAST CARD','AB23-CD45-EF67-GH89','Label','modulate:a','position:y','Idioma ignorado, falta NOME ou TEXTOS: ','Content-Type: application/json']);
const NOMES=/const COMPUTADOR|"Bia", "Caio"/,TECNICO=/JavaScriptBridge|preload\(|RegEx/;
for(const f of fs.readdirSync(path.join(proj,'scripts')).filter(f=>f.endsWith('.gd'))){
	ler('scripts/'+f).split(/\r?\n/).forEach((linha,i)=>{
		const onde=`scripts/${f}:${i+1}`,limpa=linha.replace(/"(?:[^"\\]|\\.)*"|#.*$/g,m=>m[0]==='#'?'':m);
		for(const [,v] of limpa.matchAll(/"((?:[^"\\]|\\.)*)"/g)){
			if(/^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$/.test(v)){ // uma chave inteira, ou o começo dela
				if(!INTERNOS.has(v))conferir(Object.keys(pt).some(c=>c===v||c.startsWith(v+'_')),`${onde}: falta a chave ${v}`);
			}else if(/[A-Za-zÀ-ú]{2}/.test(v)&&/[A-ZÀ-Ú ]/.test(v)&&!/^[A-Z0-9_%sd]+$/.test(v)&&!TECNICO.test(linha)&&!NOMES.test(linha))conferir(LIVRES.has(v),`${onde}: texto solto "${v}"`);
		}
		for(const [,c] of limpa.matchAll(/(?:\bfrase|(?<!criar)_frase|_contar)\("([A-Z_]+)"(?!, -1)/g)){existe(c,onde);existe(c+'_VOCE',onde);}
		for(const [,c] of limpa.matchAll(/Idiomas\.contar\("([A-Z_]+)"/g)){existe(c+'_UMA',onde);existe(c+'_VARIAS',onde);}
		for(const [,c] of limpa.matchAll(/Idiomas\.texto\("([A-Z_]+[A-Z])"\s*[,)]/g))existe(c,onde);
		for(const [,c] of limpa.matchAll(/destaque\.emit\("([A-Z ]+)"/g))existe('AVISO_'+c.replace(/ /g,'_'),onde);
	});
}
for(const c of ['DRAW','BLOCK','REVERSE'])existe('AVISO_'+c,'avisos');
for(const t of ['DANO','VIDA','ESCUDO','ENERGIA'])for(const r of ['ROLOU_','SUCESSO_','FALHA_'])for(const v of ['','_VOCE'])existe(r+t+v,'dado');
for(const c of ['ROLOU_ROXA','FALHA_ROXA','ROLOU_CHEIA'])for(const v of ['','_VOCE'])existe(c+v,'dado roxo');
// O que o servidor recusa vira uma frase.
for(const [,m] of ler('servidor/servidor.js').matchAll(/recusar\([^;]*?'([A-Z]+)'/g))existe('MENU_REDE_'+m,'servidor.js');
for(const m of ['PASSOU','FALHOU'])existe('MENU_REDE_'+m,'servidor.js');
for(const [,m] of ler('servidor/contas.js').matchAll(/motivo:'([A-Z_]+)'/g))existe('CONTA_'+m,'contas.js');
for(const [,m] of ler('leitor/leitor.js').matchAll(/textos\.([A-Z]+)/g))existe(m==='VOLTAR'?m:'LEITOR_'+m,'leitor.js');
for(const [,m] of ler('pagina.html').matchAll(/texto\.([A-Z_]+)/g))existe(m==='SOBRE'?m:'PAGINA_'+m,'pagina.html');
// As páginas não podem ter texto escrito nelas.
for(const f of ['pagina.html','privacidade.html']){
	const corpo=ler(f).replace(/<(script|style|title)[\s\S]*?<\/\1>/g,'').replace(/<!--[\s\S]*?-->/g,'');
	for(const [,t] of corpo.matchAll(/>([^<]*[A-Za-zÀ-ú]{2}[^<]*)</g))conferir(['CriticalDraw','$GODOT_HEAD_INCLUDE'].includes(t.trim()),`${f}: texto solto "${t.trim()}"`);
}
console.log(`TEXTOS: ${certos} certos, ${falhas} falhas, ${Object.keys(pt).length} chaves em ${Object.keys(idiomas).join(', ')}`);
process.exit(falhas?1:0);
