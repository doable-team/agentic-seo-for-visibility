<?php
/**
 * Test stand-in (#569, #738): an output buffer opened before Visibility's,
 * the way cache and optimiser plugins do, that rewrites the page on flush.
 * Option visibility_test_outer_buffer: "grow" adds a comment before </body>
 * (WP Super Cache / Autoptimize style), "shrink" removes the page's
 * comments and collapses whitespace (LiteSpeed Cache style). Unset: off.
 */
$visibility_test_mode = function_exists('get_option') ? get_option('visibility_test_outer_buffer', '') : '';
if ($visibility_test_mode === 'grow') {
  ob_start(function ($html) {
    return str_replace('</body>', '<!-- optimiser: ' . str_repeat('x', 200) . " -->\n</body>", $html);
  });
} elseif ($visibility_test_mode === 'shrink') {
  ob_start(function ($html) {
    return preg_replace('/>\s+</', '><', preg_replace('/<!--(?!\[).*?-->/s', '', $html));
  });
}
