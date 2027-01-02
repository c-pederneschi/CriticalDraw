// Guarda as contas e os erros dos jogadores em um banco Postgres, como o Neon.
// Para as contas, tem as mesmas três funções de bancoEmArquivo (contas.js). Os erros são de erros.js.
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
create index if not exists entradas_da_conta on entradas(conta);
create table if not exists erros(
	id text primary key,
	tipo text not null,
	texto text not null,
	versao text not null,
	aparelhos jsonb not null,
	vezes integer not null default 1,
	primeira timestamptz not null default now(),
	ultima timestamptz not null default now()
);
alter table erros add column if not exists visto text not null default '';
alter table erros add column if not exists resolvido text not null default '';
alter table erros add column if not exists voltou integer not null default 0;`;
// Em "erros": visto é a urgência que o erro tinha quando foi analisado; resolvido, a versão do jogo que o corrigiu;
// voltou, quantas vezes ele apareceu de novo depois de corrigido. Página antiga, ainda sem a correção, não conta como volta.
const VOLTOU=`(case when erros.resolvido='' or excluded.versao='' then false
	else string_to_array(excluded.versao,'.')::int[]>=string_to_array(erros.resolvido,'.')::int[] end)`;
const MAIS_ERROS=1000,APARELHOS=10; // erros diferentes guardados, e aparelhos lembrados em cada um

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
		// O mesmo erro soma uma vez e guarda o aparelho, se for outro.
		async anotarErro(erro){
			await pedir(`insert into erros(id,tipo,texto,versao,aparelhos)
				select $1,$2,$3,$4,jsonb_build_array($5::jsonb)
				where exists(select 1 from erros where id=$1) or (select count(*) from erros)<${MAIS_ERROS}
				on conflict(id) do update set vezes=erros.vezes+1,ultima=now(),versao=excluded.versao,
				voltou=erros.voltou+${VOLTOU}::int,visto=case when ${VOLTOU} then '' else erros.visto end,
				resolvido=case when ${VOLTOU} then '' else erros.resolvido end,
				aparelhos=case when erros.aparelhos @> excluded.aparelhos or jsonb_array_length(erros.aparelhos)>=${APARELHOS}
					then erros.aparelhos else erros.aparelhos||excluded.aparelhos end`,
				[erro.id,erro.tipo,erro.texto,erro.versao,JSON.stringify(erro.aparelho)]);
		},
		async listarErros(){
			return (await pedir("select id,tipo,texto,versao,aparelhos,vezes,primeira,ultima,visto,resolvido,voltou from erros where ultima>now()-interval '30 days'")).rows;
		},
		async verErro(id,nivel){await pedir('update erros set visto=$2 where id=$1',[id,nivel]);},
		// Aceita só o começo do id, desde que sirva para um erro só. Devolve se marcou.
		async resolverErro(comeco,versao){
			return (await pedir(`update erros set resolvido=$2 where id like $1||'%' and (select count(*) from erros where id like $1||'%')=1`,[comeco,versao])).rowCount===1;
		},
		async apagarErrosVelhos(){await pedir("delete from erros where ultima<now()-interval '30 days'");},
		fechar(){return poco.end();},
	};
}
module.exports={bancoPostgres};
