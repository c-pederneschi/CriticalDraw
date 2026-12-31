// Lê o QR Code da sala com a câmera, sem sair do jogo. Quem chama é scripts/menu.gd.
// A imagem é lida aqui mesmo, no aparelho: nada é enviado nem guardado.
// jsQR.js é uma biblioteca livre (veja jsQR-LICENCA.txt) e só é baixada no primeiro uso.
(function () {
	const LADO = 640; // a imagem é diminuída antes de procurar o código
	const ESPERA = 120; // milésimos entre uma procura e outra
	let baixando = null;

	// Só em celulares e tablets, e só quando o navegador deixa usar a câmera.
	window.temLeitorQR = () => navigator.maxTouchPoints > 0 && !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia);

	function baixar() {
		baixando = baixando || new Promise((ok, nao) => {
			const s = document.createElement('script');
			s.src = 'jsQR.js';
			s.onload = ok;
			s.onerror = () => { baixando = null; s.remove(); nao(new Error('jsQR')); };
			document.head.append(s);
		});
		return baixando;
	}

	// O código da sala dentro do que foi lido: o link do jogo ou só as 4 letras. "" se for outra coisa.
	// O endereço nunca é aberto: só o código é usado.
	window.codigoDoQR = function (lido) {
		lido = String(lido).trim();
		let codigo = lido;
		if (/^https?:/i.test(lido)) {
			try { codigo = new URL(lido).searchParams.get('sala') || ''; } catch (e) { return ''; }
		}
		return /^[2-9A-HJKMNP-TV-Z]{4}$/i.test(codigo) ? codigo.toUpperCase() : '';
	};

	// "textos" é um JSON com FRASE, OUTRO, NEGADA, SEM, TROCAR e VOLTAR. "aoSair" recebe o código, ou "" se a pessoa desistiu.
	window.lerQR = function (textos, aoSair) {
		if (document.getElementById('leitor')) return;
		textos = JSON.parse(textos);
		const fundo = document.createElement('div');
		fundo.id = 'leitor';
		fundo.setAttribute('role', 'dialog');
		fundo.innerHTML = '<video playsinline muted autoplay></video><div class="mira"></div><p role="status"></p><button type="button"></button>' +
			'<button type="button" class="trocar" hidden><svg viewBox="0 0 48 48" width="38" height="38" fill="none" stroke="currentColor" stroke-width="4" aria-hidden="true"><path d="M8 20a17 17 0 0 1 31-5M40 28a17 17 0 0 1-31 5"/><path d="M40 5v11H29M8 43V32h11"/><circle cx="24" cy="24" r="5"/></svg><span></span></button>';
		const [video, mira, frase, botao, trocar] = fundo.children;
		trocar.lastElementChild.textContent = textos.TROCAR;
		frase.textContent = textos.FRASE;
		botao.textContent = textos.VOLTAR;
		const tela = document.createElement('canvas');
		const lapis = tela.getContext('2d', { willReadFrequently: true });
		let camera = null, aberto = true, relogio = 0, lado = 'environment'; // a de trás; "user" é a da frente

		function sair(codigo) {
			if (!aberto) return;
			aberto = false;
			clearTimeout(relogio);
			desligar();
			document.removeEventListener('visibilitychange', escondeu);
			window.removeEventListener('keydown', tecla, true);
			fundo.remove();
			document.getElementById('canvas').focus();
			aoSair(codigo);
		}
		function desligar() {
			if (camera) camera.getTracks().forEach((t) => t.stop());
			camera = null;
		}
		function avisar(texto) {
			trocar.hidden = true;
			frase.textContent = texto;
			mira.hidden = true;
		}
		function escondeu() {
			if (document.hidden && camera) sair(''); // não deixa a câmera ligada em segundo plano
		}
		function tecla(e) {
			e.stopPropagation(); // o jogo atrás não recebe as teclas
			if (e.key === 'Escape') sair('');
		}
		function procurar() {
			if (!aberto) return;
			const w = video.videoWidth, h = video.videoHeight;
			if (w && h) {
				const menor = Math.min(1, LADO / Math.max(w, h));
				tela.width = Math.round(w * menor);
				tela.height = Math.round(h * menor);
				lapis.drawImage(video, 0, 0, tela.width, tela.height);
				const achado = window.jsQR(lapis.getImageData(0, 0, tela.width, tela.height).data, tela.width, tela.height, { inversionAttempts: 'dontInvert' });
				if (achado && achado.data) {
					const codigo = window.codigoDoQR(achado.data);
					if (codigo) return sair(codigo);
					frase.textContent = textos.OUTRO;
				}
			}
			relogio = setTimeout(procurar, ESPERA);
		}

		async function ligar() {
			const nova = await navigator.mediaDevices.getUserMedia({ audio: false, video: { facingMode: lado, width: { ideal: 1280 }, height: { ideal: 720 } } });
			if (!aberto) return nova.getTracks().forEach((t) => t.stop()); // desistiu antes de a câmera abrir
			camera = nova;
			video.srcObject = nova;
			video.classList.toggle('espelho', lado === 'user'); // só na tela: ajuda a mirar com a da frente
			const tocando = video.play();
			if (tocando) tocando.catch(() => {});
		}
		// O celular só abre uma câmera de cada vez: desliga uma antes de ligar a outra.
		async function mudar() {
			trocar.disabled = true;
			desligar();
			lado = lado === 'user' ? 'environment' : 'user';
			try {
				await ligar();
			} catch (e) { // a outra não abriu: volta para a que funcionava
				lado = lado === 'user' ? 'environment' : 'user';
				await ligar().catch(falhou);
			}
			frase.textContent = mira.hidden ? frase.textContent : textos.FRASE;
			trocar.disabled = false;
		}
		function falhou(erro) {
			if (!aberto) return;
			console.warn('leitor de QR:', erro && erro.name);
			clearTimeout(relogio);
			desligar();
			avisar(erro && erro.name === 'NotAllowedError' ? textos.NEGADA : textos.SEM);
		}

		botao.onclick = () => sair('');
		trocar.onclick = mudar;
		document.addEventListener('visibilitychange', escondeu);
		window.addEventListener('keydown', tecla, true);
		// Se só o jogo estiver em tela cheia, a página de fora não aparece.
		const cheia = document.fullscreenElement || document.webkitFullscreenElement;
		if (cheia && cheia.id === 'canvas') (document.exitFullscreen || document.webkitExitFullscreen).call(document);
		document.body.append(fundo);
		botao.focus();

		Promise.all([ligar(), baixar()]).then(async () => {
			if (!aberto) return;
			procurar();
			// Só depois da permissão o navegador conta quantas câmeras existem.
			const aparelhos = await navigator.mediaDevices.enumerateDevices().catch(() => []);
			trocar.hidden = aparelhos.filter((a) => a.kind === 'videoinput').length < 2;
		}).catch(falhou);
	};
}());
