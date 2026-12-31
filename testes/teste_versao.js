// Avisa quando o jogo mudou e o número da versão não. Rode antes do commit: node testes/teste_versao.js
const fs=require('fs'),path=require('path'),{execFileSync}=require('child_process'),proj=path.join(__dirname,'..');
const git=(...a)=>execFileSync('git',['-c','core.quotepath=false',...a],{cwd:proj,encoding:'utf8',stdio:['ignore','pipe','ignore']});
const achar=t=>(t.match(/^config\/version="(\d+)\.(\d+)\.(\d+)"/m)||[]).slice(1).map(Number);
const agora=achar(fs.readFileSync(path.join(proj,'project.godot'),'utf8')),antes=achar(git('show','HEAD:project.godot'));
const jogo=/^(scripts|idiomas|leitor|servidor)\/|^(project\.godot|main\.tscn|pagina\.html|privacidade\.html|icon\.svg|abertura\.png)$/;
const mudou=[...new Set((git('diff','--name-only','HEAD')+git('ls-files','--others','--exclude-standard')).split('\n'))].filter(f=>jogo.test(f));
const erros=[],topo=(fs.readFileSync(path.join(proj,'VERSOES.md'),'utf8').match(/^\| (\d+\.\d+\.\d+) \|/m)||[])[1];
const maior=(a,b)=>{for(let i=0;i<3;i++)if(a[i]!==b[i])return a[i]>b[i];return false;};
if(agora.length!==3)erros.push('project.godot precisa de config/version com três números');
else{
	if(antes.length===3&&mudou.length&&!maior(agora,antes))erros.push(`o jogo mudou (${mudou.join(', ')}) e a versão continua ${antes.join('.')}`);
	if(topo!==agora.join('.'))erros.push(`a primeira linha de VERSOES.md é ${topo}, e o jogo está em ${agora.join('.')}`);
	const pagina=path.join(proj,'site','privacidade.html');
	if(!fs.readFileSync(pagina,'utf8').includes(' '+agora.join('.')))erros.push('site/ foi gerado com outra versão: gere de novo');
}
for(const e of erros)console.log('FALHOU: '+e);
console.log(erros.length?`VERSAO: ${erros.length} falhas`:`VERSAO: ${agora.join('.')} certa`);
process.exit(erros.length?1:0);
