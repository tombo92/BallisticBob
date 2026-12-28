// Starts the game and shows how far it is. The loading page stays until the
// engine has drawn its first pictures: before that the canvas is only blue,
// and for a player a blue screen is a broken game.
(function () {
	const CONFIG = JSON.parse(document.getElementById('godot-config').textContent);
	const THREADS = JSON.parse(document.getElementById('godot-threads').textContent);
	const PICTURES = 4; // the first ones compile the shaders
	const STUCK_AFTER = 20000; // ms without a new byte
	const UPRIGHT = '(orientation: portrait) and (pointer: coarse)'; // as in shell.html
	const SETTLE = 400; // ms until a turned phone has drawn the page anew

	const status = document.getElementById('status');
	const what = document.getElementById('status-what');
	const fill = document.getElementById('status-fill');
	const reason = document.getElementById('status-reason');
	let loaded = -1;
	let stuck = 0;

	document.getElementById('status-again').addEventListener('click', () => window.location.reload());

	function watch() {
		clearTimeout(stuck);
		status.classList.remove('stuck');
		stuck = setTimeout(() => {
			reason.textContent = 'The connection is very slow or has dropped.';
			status.classList.add('stuck');
		}, STUCK_AFTER);
	}

	function fail(err) {
		console.error(err);
		clearTimeout(stuck);
		reason.textContent = 'The game could not start. ' + (err instanceof Error ? err.message : String(err || ''));
		status.classList.remove('stuck', 'building');
		status.classList.add('failed');
	}

	function progress(current, total) {
		if (current === loaded) {
			return;
		}
		loaded = current;
		watch();
		if (total > 0) {
			fill.style.transform = 'scaleX(' + Math.min(1, current / total) + ')';
		}
	}

	// From here on the engine blocks the page; the CSS goes on by itself.
	function build() {
		clearTimeout(stuck);
		status.classList.remove('stuck');
		fill.style.transform = '';
		what.textContent = 'Building the planet';
		status.classList.add('building');
	}

	// Building blocks the page, and a phone turned meanwhile stays blank until it
	// is done. So it waits for a phone held sideways.
	function sideways() {
		const upright = window.matchMedia(UPRIGHT);
		return new Promise((resolve) => {
			if (!upright.matches) {
				resolve();
				return;
			}
			clearTimeout(stuck);
			const turned = () => {
				if (!upright.matches) {
					upright.removeEventListener('change', turned);
					setTimeout(resolve, SETTLE);
				}
			};
			upright.addEventListener('change', turned);
		});
	}

	// Lets the browser show the loading page before the engine blocks it.
	function painted() {
		return new Promise((resolve) => requestAnimationFrame(() => setTimeout(resolve, 50)));
	}

	function reveal(left) {
		if (left > 0) {
			requestAnimationFrame(() => reveal(left - 1));
			return;
		}
		status.classList.add('done');
		setTimeout(() => status.remove(), 600);
	}

	const missing = Engine.getMissingFeatures({ threads: THREADS });
	if (missing.length !== 0) {
		fail('This browser lacks: ' + missing.join(', '));
		return;
	}
	watch();
	// Engine.startGame() in two steps: fetch everything, then start.
	const engine = new Engine(Object.assign({}, CONFIG, { onProgress: progress }));
	const pack = CONFIG.mainPack || CONFIG.executable + '.pck';
	Promise.all([engine.init(CONFIG.executable), engine.preloadFile(pack, pack)])
		.then(sideways)
		.then(() => {
			build();
			return painted();
		})
		.then(() => engine.start({ args: ['--main-pack', pack].concat(CONFIG.args) }))
		.then(() => reveal(PICTURES), fail);
}());
