require("full-border"):setup()

require("term-cwd"):setup({
	-- Available values: OSC7 (default on unix), OSC9_9 (default on windows)
	osc = "OSC7",
})

-- duckdb preview plugin: setup() is mandatory, even with no options.
-- It fills the plugin's internal options table (mode, cache size, column
-- width, ...). Without it get_opts("mode") returns nil and peek() dies in
-- get_cache_path() with "attempt to concatenate a nil value".
require("duckdb"):setup({
	-- "summarized" = one row of stats per column (the plugin default),
	-- "standard"  = the first rows as a normal table.
	-- Other options and their defaults: minmax_column_width = 21,
	-- row_id = false, column_fit_factor = 10, cache_size = 500.
	-- Press K at the top of a preview to toggle modes at runtime.
	mode = "summarized",
})
