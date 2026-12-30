// Guarda as contas em um banco Postgres, como o Neon. Tem as mesmas três funções de bancoEmArquivo (contas.js).
// O endereço do banco tem a senha dentro: ele só pode vir da variável DATABASE_URL, e nunca vai para o registro.
// Antes de usar: npm install --prefix servidor
const TABELAS=`
create table if not exists contas(
	id uuid primary key,
	nome text not null,
	unico text not null unique,
	criada date not null
);
create table if not exists entradas(
	tipo text not null,
	valor text not null,
	conta uuid not null references contas(id) on delete cascade,
	primary key(tipo,valor)
);
create index if not exists entradas_da_conta on entradas(conta);`;

function bancoPostgres(endereco){
	const {Pool}=require('pg');
	const url=new URL(endereco),local=['localhost','127.0.0.1','[::1]'].includes(url.hostname);
	if(!/^postgres(ql)?:$/.test(url.protocol)||!url.hostname)throw Object.assign(new Error('Endereço de banco inválido'),{code:'ENDERECO'});
	url.search=''; // a segurança da conexão é decidida aqui, e não no endereço
	const poco=new Pool({connectionString:url.href,ssl:!local,max:3,idleTimeoutMillis:10e3,connectionTimeoutMillis:15e3,query_timeout:15e3});
	// O Neon dorme depois de 5 minutos e derruba as conexões paradas. Sem isto, o servidor inteiro cairia junto.
	poco.on('error',erro=>console.error('Uma conexão parada com o banco caiu:',erro.message));
	let pronto=null;
	const pedir=async(sql,valores)=>{
		pronto??=poco.query(TABELAS).catch(erro=>{pronto=null;throw erro;}); // se falhar, tenta de novo no próximo pedido
		await pronto;
		return poco.query(sql,valores);
	};
	return {
		// Um comando só: ou entram a conta e a chave, ou não entra nada.
		async criar(conta){
			const feito=await pedir(`with nova as (
					insert into contas(id,nome,unico,criada) values($1,$2,$3,$4) on conflict(unico) do nothing returning id)
				insert into entradas(tipo,valor,conta)
				select e.tipo,e.valor,nova.id from nova,jsonb_to_recordset($5::jsonb) as e(tipo text,valor text)`,
				[conta.id,conta.nome,conta.unico,conta.criada,JSON.stringify(conta.entradas)]);
			return feito.rowCount>0;
		},
		async achar(resumo){
			const achado=await pedir(`select c.id,c.nome,c.unico from contas c join entradas e on e.conta=c.id where e.tipo='chave' and e.valor=$1`,[resumo]);
			return achado.rows[0]||null;
		},
		async excluir(resumo){
			const feito=await pedir(`delete from contas where id=(select conta from entradas where tipo='chave' and valor=$1)`,[resumo]);
			return feito.rowCount>0;
		},
		fechar(){return poco.end();},
	};
}
module.exports={bancoPostgres};
