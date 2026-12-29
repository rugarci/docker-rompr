<?php
// Alpine (musl libc) has no GLOB_BRACE: PHP does not define the constant and RompR dies with
// "Undefined constant GLOB_BRACE". The Dockerfile rewrites glob(PATTERN, GLOB_BRACE) calls to
// rompr_glob_brace(PATTERN), which expands {a,b,c} alternatives itself. Loaded with auto_prepend_file.
if (!function_exists('rompr_glob_brace')) {
	function rompr_glob_brace($pattern) {
		if (!preg_match('/\{([^{}]*)\}/', $pattern, $m, PREG_OFFSET_CAPTURE)) {
			$r = glob($pattern);
			return $r === false ? [] : $r;
		}
		$out = [];
		foreach (explode(',', $m[1][0]) as $alt) {
			$p = substr($pattern, 0, $m[0][1]).$alt.substr($pattern, $m[0][1] + strlen($m[0][0]));
			$out = array_merge($out, rompr_glob_brace($p));
		}
		return array_values(array_unique($out));
	}
}
