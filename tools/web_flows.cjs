// A visitor's paths through the booth's screens, for tools/web_play.cjs (which runs them):
// loading and its failures, the title's three parts, the result, the name, the board, the day
// turning over, the operator menu from every screen, keyboard, gamepad and phone.
// Each scenario gets `open(opts)`, which loads the game in a fresh browser profile.
const { sleep } = require("./web_play.cjs");

// Sticks the page for `long` ms, `after` ms after the loading screen says the build passed:
// what a slow phone does while the engine draws its first frames.
const STALL = ([after, long]) => {
	addEventListener("DOMContentLoaded", () => {
		const boot = document.getElementById("boot");
		new MutationObserver((_, o) => {
			if (boot.getAttribute("aria-busy") !== "false") return;
			o.disconnect();
			setTimeout(() => { const end = performance.now() + long; while (performance.now() < end) {} }, after);
		}).observe(boot, { attributes: true });
	});
};

const SCENARIOS = {
	// The loading screen leaves even when the page hitches during the duck's closing quack.
	// (?sim plays the loading screen without the engine.)
	async loading_stall(open) {
		for (const [after, long] of [[300, 700], [300, 1500], [0, 900], [520, 700]]) {
			const s = await open({ unready: true, query: "?sim=1.5", init: [[STALL, [after, long]]], size: "390x844" });
			await s.page.waitForSelector('#boot[aria-busy="false"]', { timeout: 20000 });
			const left = await s.page.waitForSelector("#boot", { state: "detached", timeout: 8000 }).then(() => true, () => false);
			s.check(left, `the loading screen leaves after a ${long} ms hitch ${after} ms into its ending`);
			await s.close();
		}
	},
};

module.exports = { SCENARIOS, LONG: [] };
