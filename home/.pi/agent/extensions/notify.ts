import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Post an iTerm2 Notification Center alert (OSC 9) whenever pi blocks on the user:
// no-fly approvals and ask_user questions both go through ctx.ui, which fires ui_prompt_start.
export default function (pi: ExtensionAPI) {
	pi.on("ui_prompt_start", async (event, ctx) => {
		if (!ctx.hasUI) return;
		// strip control chars so a multi-line prompt can't break the escape sequence
		const what = (event.title ?? event.kind).replace(/[\x00-\x1f\x7f]+/g, " ").trim().slice(0, 120);
		process.stdout.write(`\x1b]9;pi is waiting on you: ${what}\x07`);
	});
}
