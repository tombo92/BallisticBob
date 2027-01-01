// The arcade's leaderboard for the game (game/arcade_board.gd). The homeserver
// knows from its own login cookie who plays; the game never learns a name.
(function () {
	const GAME = 'conquest';

	window.BobBoard = {
		// Sends the last wave of a run; done() gets the HTTP status, 0 without a line.
		send(wave, done) {
			fetch('/api/scores', {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({ game: GAME, score: wave }),
				keepalive: true,
			}).then((answer) => done(answer.status)).catch(() => done(0));
		},

		// done() gets the best players as JSON text, '' if they did not come.
		top(done) {
			fetch('/api/leaderboard/' + GAME).then((answer) => {
				if (!answer.ok) {
					throw new Error(answer.statusText);
				}
				return answer.text();
			}).then(done).catch(() => done(''));
		},
	};
}());
