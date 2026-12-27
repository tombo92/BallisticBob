// Starts the game and shows how far it is. The loading page stays until the
// engine has drawn its first pictures: before that the canvas is only blue,
// and for a player a blue screen is a broken game.
(function () {
	const CONFIG = JSON.parse(document.getElementById('godot-config').textContent);
	const THREADS = JSON.parse(document.getElementById('godot-threads').textContent);
	const PICTURES = 4; // the first ones compile the shaders
	const STUCK_AFTER = 20000; // ms without a new byte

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
			if (current >= total) {
				build();
			}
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
	new Engine(CONFIG).startGame({ onProgress: progress }).then(() => {
		build();
		reveal(PICTURES);
	}, fail);
}());
