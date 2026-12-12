// Reader view for the shared family login: lands on the shared timeline,
// stays there, and gets the styling in reader.css. Accounts that are not
// listed in READERS see the normal Memos interface.
(function () {
	var READERS = ["familie"];
	var TITLE = "Lilian & Fabiën";
	var INTRO =
		"Hier volg je updates van Lilian en Fabiën. Leuk dat je mee leest! " +
		"Je gebruikt een gedeeld account en kunt zelf geen berichten plaatsen.";
	// The timeline and the sign-in page.
	var ALLOWED = /^\/(explore|auth)/;
	var TOKEN_KEY = "memos_access_token";

	// Memos keeps the signed-in account's access token in localStorage; its
	// payload names the account.
	function username() {
		try {
			var payload = localStorage.getItem(TOKEN_KEY).split(".")[1];
			payload = payload.replace(/-/g, "+").replace(/_/g, "/");
			return JSON.parse(atob(payload)).username || null;
		} catch (e) {
			return null;
		}
	}

	function signOut() {
		var token = localStorage.getItem(TOKEN_KEY);
		// The same call the Memos menu makes; it also clears the session cookie.
		fetch("/memos.api.AuthService/SignOut", {
			method: "POST",
			credentials: "include",
			headers: { "Content-Type": "application/json", Authorization: "Bearer " + token },
			body: "{}",
		}).finally(function () {
			localStorage.removeItem(TOKEN_KEY);
			location.assign("/auth");
		});
	}

	function addIntro() {
		if (document.querySelector(".bl-intro")) return;
		var root = document.getElementById("root");
		if (!root) return;
		var intro = document.createElement("div");
		intro.className = "bl-intro";
		var title = document.createElement("h1");
		title.textContent = TITLE;
		var text = document.createElement("p");
		text.textContent = INTRO;
		var out = document.createElement("button");
		out.type = "button";
		out.textContent = "Uitloggen";
		out.addEventListener("click", signOut);
		intro.append(title, text, out);
		// Outside #root, so Memos never re-renders it away.
		root.parentNode.insertBefore(intro, root);
	}

	function update() {
		var onSignIn = /^\/auth/.test(location.pathname);
		var reader = !onSignIn && READERS.indexOf(username()) !== -1;
		document.documentElement.classList.toggle("bl-reader", reader);
		if (!reader) return;
		addIntro();
		if (!ALLOWED.test(location.pathname)) {
			history.replaceState(null, "", "/explore");
			window.dispatchEvent(new PopStateEvent("popstate"));
		}
	}

	// Readers never need the "Welcome to Memos" tour.
	READERS.forEach(function (name) {
		try {
			localStorage.setItem("memos-welcome-guide-dismissed:users/" + name, "true");
		} catch (e) {}
	});

	update();
	setInterval(update, 250);
})();
