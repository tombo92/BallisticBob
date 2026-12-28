// Plays the music for the game (scenes/music.gd). The browser unpacks a track
// beside the page's own thread; inside the engine that stopped the picture for
// up to half a second each time another track began.
(function () {
	const Context = window.AudioContext || window.webkitAudioContext;
	const files = {}; // track -> the packed file; unpacked ones take 30 MB each
	let context = null;
	let held = false;
	let playing = null; // {source, gain, loud}
	let turn = 0; // counts the changes, a track that comes too late is dropped

	function wake() {
		if (Context && context === null) {
			context = new Context();
		}
		if (context !== null && !held && context.state !== 'running') {
			context.resume().catch(() => {});
		}
	}

	function ramp(gain, to, seconds) {
		const now = context.currentTime;
		gain.cancelScheduledValues(now);
		gain.setValueAtTime(gain.value, now);
		gain.linearRampToValueAtTime(to, now + seconds);
	}

	function stop(seconds) {
		turn++;
		if (playing !== null) {
			ramp(playing.gain.gain, 0, seconds);
			playing.source.stop(context.currentTime + seconds);
			playing = null;
		}
	}

	// Browsers give sound only to a hand on the page, and take it away again
	// for a phone call.
	for (const what of ['pointerup', 'touchend', 'click', 'keydown']) {
		window.addEventListener(what, wake, { capture: true, passive: true });
	}

	window.BobMusic = {
		// done() gets 1, or 0 when the file did not come.
		load(track, done) {
			fetch('music_' + track + '.ogg').then((answer) => {
				if (!answer.ok) {
					throw new Error(answer.statusText);
				}
				return answer.arrayBuffer();
			}).then((file) => {
				files[track] = file;
				done(1);
			}).catch(() => done(0));
		},

		// `from` seconds into the track; failed() when this browser cannot unpack it.
		start(track, loud, from, fade, loop, failed) {
			wake();
			stop(fade);
			if (context === null) {
				failed();
				return;
			}
			const mine = turn;
			const asked = context.currentTime;
			context.decodeAudioData(files[track].slice(0)).then((sound) => {
				const late = from > 0 ? from + context.currentTime - asked : 0;
				if (mine !== turn || late >= sound.duration - 1) {
					return;
				}
				const source = context.createBufferSource();
				const gain = context.createGain();
				source.buffer = sound;
				source.loop = loop;
				source.connect(gain).connect(context.destination);
				gain.gain.value = 0;
				source.start(0, late);
				playing = { source, gain, loud };
				ramp(gain.gain, loud, fade);
			}, () => {
				if (mine === turn) {
					failed();
				}
			});
		},

		stop,

		// Quieter for a jingle.
		dip(share, seconds) {
			if (playing === null) {
				return;
			}
			const gain = playing.gain.gain;
			const now = context.currentTime;
			ramp(gain, playing.loud * share, 0.12);
			gain.setValueAtTime(playing.loud * share, now + 0.12 + seconds);
			gain.linearRampToValueAtTime(playing.loud, now + 0.92 + seconds);
		},

		// While nobody looks at the page.
		hold(on) {
			held = on;
			if (context === null) {
				return;
			}
			if (on) {
				context.suspend().catch(() => {});
			} else {
				wake();
			}
		},
	};
}());
