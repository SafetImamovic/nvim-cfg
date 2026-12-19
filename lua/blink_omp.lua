-- blink.cmp source: completes OpenMP directives, clauses and clause arguments
-- on `#pragma omp` lines in C/C++ (clangd offers nothing there).

local KIND = vim.lsp.protocol.CompletionItemKind
local SNIPPET = vim.lsp.protocol.InsertTextFormat.Snippet

-- Clauses: `args` marks clauses written as `name(...)`.
local clauses = {
        ["if"] = { args = true, doc = "Conditional execution: `if([modifier:] expr)`" },
        num_threads = { args = true, doc = "Number of threads in the team" },
        default = { args = true, doc = "Default data-sharing attribute" },
        private = { args = true, doc = "Each thread gets an uninitialized copy" },
        firstprivate = { args = true, doc = "Private copy initialized from the original" },
        lastprivate = { args = true, doc = "Private copy; value of the last iteration is written back" },
        shared = { args = true, doc = "Variables shared by all threads" },
        copyin = { args = true, doc = "Copy master's threadprivate value to the team" },
        copyprivate = { args = true, doc = "Broadcast a private value from the single thread" },
        reduction = { args = true, doc = "`reduction(op:list)` combine private copies at the end" },
        in_reduction = { args = true, doc = "Participate in an enclosing task reduction" },
        task_reduction = { args = true, doc = "Reduction over the tasks of a taskgroup" },
        proc_bind = { args = true, doc = "Thread affinity policy" },
        allocate = { args = true, doc = "Allocator for private variables" },
        linear = { args = true, doc = "`linear(list[:step])` variable linear in the iteration" },
        schedule = { args = true, doc = "`schedule([modifier:]kind[, chunk])` iteration distribution" },
        collapse = { args = true, doc = "Number of nested loops to collapse" },
        ordered = { doc = "Loop contains an `ordered` region" },
        nowait = { doc = "Remove the implicit barrier at the end" },
        order = { args = true, doc = "`order(concurrent)` iterations may run in any order" },
        safelen = { args = true, doc = "Max distance between concurrent SIMD iterations" },
        simdlen = { args = true, doc = "Preferred number of SIMD lanes" },
        aligned = { args = true, doc = "`aligned(list[:alignment])`" },
        nontemporal = { args = true, doc = "Accesses have no temporal locality" },
        untied = { doc = "Task may resume on a different thread" },
        final = { args = true, doc = "Child tasks run undeferred when expr is true" },
        mergeable = { doc = "Task may share the generating task's data environment" },
        depend = { args = true, doc = "`depend(type:list)` task dependences" },
        priority = { args = true, doc = "Task scheduling priority hint" },
        detach = { args = true, doc = "Detachable task completion event" },
        affinity = { args = true, doc = "Task affinity hint" },
        grainsize = { args = true, doc = "Iterations per generated task" },
        num_tasks = { args = true, doc = "Number of tasks to generate" },
        nogroup = { doc = "No implicit taskgroup" },
        device = { args = true, doc = "Target device number" },
        map = { args = true, doc = "`map([type:]list)` map variables to the device" },
        is_device_ptr = { args = true, doc = "Pointers already holding device addresses" },
        has_device_addr = { args = true, doc = "Variables with valid device addresses" },
        use_device_ptr = { args = true, doc = "Use device pointers inside the region" },
        use_device_addr = { args = true, doc = "Use device addresses inside the region" },
        defaultmap = { args = true, doc = "`defaultmap(behavior[:category])`" },
        thread_limit = { args = true, doc = "Max threads per team" },
        num_teams = { args = true, doc = "Number of teams" },
        dist_schedule = { args = true, doc = "`dist_schedule(static[, chunk])`" },
        to = { args = true, doc = "Copy to device" },
        from = { args = true, doc = "Copy from device" },
        enter = { args = true, doc = "Declare target list items" },
        link = { args = true, doc = "Declare target link list items" },
        device_type = { args = true, doc = "Device type for declare target" },
        bind = { args = true, doc = "Binding region of a `loop` construct" },
        filter = { args = true, doc = "Thread number executing the masked region" },
        hint = { args = true, doc = "Synchronization hint" },
        uniform = { args = true, doc = "Arguments with the same value across SIMD lanes" },
        inbranch = { doc = "Always called from inside a conditional" },
        notinbranch = { doc = "Never called from inside a conditional" },
        read = { doc = "Atomic read" },
        write = { doc = "Atomic write" },
        update = { doc = "Atomic update (default)" },
        capture = { doc = "Atomic update that captures the value" },
        compare = { doc = "Atomic compare (and swap)" },
        seq_cst = { doc = "Sequentially consistent memory order" },
        acq_rel = { doc = "Acquire-release memory order" },
        acquire = { doc = "Acquire memory order" },
        release = { doc = "Release memory order" },
        relaxed = { doc = "Relaxed memory order" },
        threads = { doc = "`ordered threads`" },
        simd = { doc = "`ordered simd`" },
}

-- Values offered right after `clause(`.
local clause_values = {
        schedule = { "static", "dynamic", "guided", "auto", "runtime", "monotonic:", "nonmonotonic:" },
        default = { "shared", "none", "firstprivate", "private" },
        proc_bind = { "primary", "master", "close", "spread" },
        reduction = { "+:", "*:", "-:", "&:", "|:", "^:", "&&:", "||:", "max:", "min:" },
        map = { "to:", "from:", "tofrom:", "alloc:", "release:", "delete:", "always,", "close," },
        depend = { "in:", "out:", "inout:", "mutexinoutset:", "inoutset:", "depobj:" },
        order = { "concurrent" },
        dist_schedule = { "static" },
        defaultmap = { "alloc", "to", "from", "tofrom", "firstprivate", "none", "default", "present" },
        bind = { "teams", "parallel", "thread" },
        lastprivate = { "conditional:" },
        device_type = { "host", "nohost", "any" },
        ["if"] = { "parallel:", "task:", "taskloop:", "target:", "simd:", "cancel:" },
}
clause_values.in_reduction = clause_values.reduction
clause_values.task_reduction = clause_values.reduction

-- Clauses of each base construct; combined constructs take the union of their words.
local construct_clauses = {
        parallel = { "if", "num_threads", "default", "private", "firstprivate", "shared", "copyin", "reduction", "proc_bind", "allocate" },
        ["for"] = { "private", "firstprivate", "lastprivate", "linear", "reduction", "schedule", "collapse", "ordered", "nowait", "allocate", "order" },
        loop = { "bind", "collapse", "order", "private", "lastprivate", "reduction" },
        sections = { "private", "firstprivate", "lastprivate", "reduction", "allocate", "nowait" },
        single = { "private", "firstprivate", "copyprivate", "allocate", "nowait" },
        scope = { "private", "firstprivate", "reduction", "allocate", "nowait" },
        simd = { "if", "safelen", "simdlen", "linear", "aligned", "nontemporal", "private", "lastprivate", "reduction", "collapse", "order" },
        task = { "if", "final", "untied", "default", "mergeable", "private", "firstprivate", "shared", "in_reduction", "depend", "priority", "allocate", "detach", "affinity" },
        taskloop = { "if", "shared", "private", "firstprivate", "lastprivate", "reduction", "in_reduction", "default", "grainsize", "num_tasks", "collapse", "final", "priority", "untied", "mergeable", "nogroup", "allocate" },
        taskgroup = { "task_reduction", "allocate" },
        taskwait = { "depend", "nowait" },
        flush = { "acq_rel", "release", "acquire", "seq_cst" },
        critical = { "hint" },
        masked = { "filter" },
        ordered = { "threads", "simd", "depend" },
        atomic = { "read", "write", "update", "capture", "compare", "seq_cst", "acq_rel", "acquire", "release", "relaxed", "hint" },
        target = { "if", "device", "private", "firstprivate", "in_reduction", "map", "is_device_ptr", "has_device_addr", "defaultmap", "nowait", "depend", "allocate", "thread_limit" },
        teams = { "num_teams", "thread_limit", "default", "private", "firstprivate", "shared", "reduction", "allocate" },
        distribute = { "private", "firstprivate", "lastprivate", "collapse", "dist_schedule", "allocate", "order" },
        cancel = { "parallel", "sections", "for", "taskgroup", "if" },
        ["cancellation point"] = { "parallel", "sections", "for", "taskgroup" },
        ["target data"] = { "if", "device", "map", "use_device_ptr", "use_device_addr" },
        ["target enter data"] = { "if", "device", "map", "depend", "nowait" },
        ["target exit data"] = { "if", "device", "map", "depend", "nowait" },
        ["target update"] = { "if", "device", "to", "from", "depend", "nowait" },
        ["declare simd"] = { "simdlen", "linear", "aligned", "uniform", "inbranch", "notinbranch" },
        ["declare target"] = { "to", "link", "enter", "device_type" },
}

local directive_docs = {
        parallel = "Fork a team of threads that execute the region",
        ["for"] = "Distribute loop iterations among the team",
        ["parallel for"] = "Parallel region containing a single worksharing loop",
        ["parallel for simd"] = "Parallel worksharing loop, vectorized",
        ["for simd"] = "Worksharing loop, vectorized",
        sections = "Distribute `section` blocks among the team",
        ["parallel sections"] = "Parallel region containing a single sections construct",
        section = "One block of a `sections` construct",
        single = "Block executed by one thread",
        scope = "Structured block with private/reduction data for the team",
        simd = "Vectorize the loop",
        loop = "Loop whose iterations may run concurrently",
        ["parallel loop"] = "Parallel region containing a loop construct",
        task = "Create an explicit task",
        taskloop = "Split loop iterations into tasks",
        ["taskloop simd"] = "Taskloop with vectorized chunks",
        taskgroup = "Wait for all descendant tasks at the end",
        taskwait = "Wait for child tasks",
        taskyield = "Allow the current task to be suspended",
        barrier = "Wait for all threads of the team",
        critical = "Mutual exclusion: `critical [(name)]`",
        master = "Block executed by the master thread (deprecated: use masked)",
        masked = "Block executed by the primary (or filtered) thread",
        ["parallel masked"] = "Parallel region containing a masked construct",
        ordered = "Execute in loop iteration order",
        atomic = "Atomic memory update",
        flush = "Memory consistency point",
        ["threadprivate"] = "`threadprivate(list)` per-thread global variables",
        cancel = "Request cancellation of the innermost construct",
        ["cancellation point"] = "Check for cancellation requests",
        target = "Offload the region to a device",
        ["target data"] = "Map variables for the duration of the region",
        ["target enter data"] = "Map variables to the device",
        ["target exit data"] = "Unmap variables from the device",
        ["target update"] = "Synchronize mapped variables",
        teams = "Create a league of thread teams",
        distribute = "Distribute loop iterations across teams",
        ["declare simd"] = "Generate SIMD versions of a function",
        ["declare target"] = "Make declarations available on the device",
        ["end declare target"] = "End a `declare target` region",
        ["declare reduction"] = "`declare reduction(id : type : combiner)` user-defined reduction",
        requires = "Implementation requirements",
}

local combined = {
        "parallel for simd", "for simd", "parallel sections", "parallel loop", "taskloop simd", "parallel masked",
        "target parallel", "target parallel for", "target parallel for simd", "target simd", "target teams",
        "target teams distribute", "target teams distribute parallel for", "target teams distribute parallel for simd",
        "target teams distribute simd", "target teams loop", "target parallel loop", "teams distribute",
        "teams distribute parallel for", "teams distribute parallel for simd", "teams distribute simd", "teams loop",
        "distribute simd", "distribute parallel for", "distribute parallel for simd",
}

local directives = vim.tbl_keys(directive_docs)
vim.list_extend(directives, combined)
table.sort(directives)

local function is_prefix_of_directive(words)
        local prefix = words .. " "
        for _, d in ipairs(directives) do
                if d == words or vim.startswith(d, prefix) then
                        return true
                end
        end
        return false
end

local function clauses_for(directive)
        if construct_clauses[directive] then
                return construct_clauses[directive]
        end
        local names, seen = {}, {}
        for word in directive:gmatch("%S+") do
                for _, c in ipairs(construct_clauses[word] or {}) do
                        if not seen[c] then
                                seen[c] = true
                                table.insert(names, c)
                        end
                end
        end
        return names
end

local function doc(text)
        return text and { kind = "markdown", value = text } or nil
end

local function directive_items(typed)
        local items = {}
        local prefix = typed == "" and "" or typed .. " "
        for _, d in ipairs(directives) do
                if vim.startswith(d, prefix) and d ~= typed then
                        local rest = d:sub(#prefix + 1)
                        table.insert(items, {
                                label = rest,
                                kind = KIND.Keyword,
                                insertText = rest .. " ",
                                documentation = doc("`#pragma omp " .. d .. "`\n\n" .. (directive_docs[d] or "Combined construct")),
                        })
                end
        end
        return items
end

local function clause_items(directive)
        local items = {}
        for _, name in ipairs(clauses_for(directive)) do
                local c = clauses[name] or {}
                table.insert(items, {
                        label = name,
                        kind = KIND.Property,
                        insertText = c.args and (name .. "($1)") or (name .. " "),
                        insertTextFormat = c.args and SNIPPET or nil,
                        labelDetails = c.args and { detail = "(…)" } or nil,
                        documentation = doc(c.doc),
                })
        end
        return items
end

local function value_items(values)
        local items = {}
        for _, v in ipairs(values) do
                table.insert(items, { label = v, kind = KIND.EnumMember, insertText = v })
        end
        return items
end

-- Text after `#pragma omp`, or nil when the line before the cursor is not an OpenMP pragma.
local function omp_rest(before)
        return before:match("^%s*#%s*pragma%s+omp%s+(.*)$")
end

local function items_for(before)
        if before:match("^%s*#%s*pragma%s+[%w_]*$") then
                return { { label = "omp", kind = KIND.Keyword, insertText = "omp ", documentation = doc("OpenMP directive") } }
        end

        local rest = omp_rest(before)
        if not rest then
                return {}
        end

        -- Inside an unclosed `clause(`: offer that clause's values.
        local depth, open = 0, nil
        for i = 1, #rest do
                local ch = rest:sub(i, i)
                if ch == "(" then
                        depth, open = depth + 1, depth == 0 and i or open
                elseif ch == ")" then
                        depth = math.max(depth - 1, 0)
                        if depth == 0 then
                                open = nil
                        end
                end
        end
        if open then
                local name = rest:sub(1, open - 1):match("([%w_]+)%s*$")
                local arg = rest:sub(open + 1):gsub("[%w_]*$", "")
                local values = name and clause_values[name]
                if values and (arg:match("^%s*$") or (name == "schedule" and arg:match("^%s*%a+:%s*$"))) then
                        return value_items(name == "schedule" and arg ~= "" and { "static", "dynamic", "guided", "auto", "runtime" } or values)
                end
                return {}
        end

        -- Leading words that still spell a directive; anything after them is clauses.
        local words = rest:gsub("%b()", " "):gsub("[%w_]*$", "")
        local directive = ""
        local has_clauses = false
        for word in words:gmatch("[%w_]+") do
                local candidate = directive == "" and word or directive .. " " .. word
                if not has_clauses and is_prefix_of_directive(candidate) then
                        directive = candidate
                else
                        has_clauses = true
                end
        end

        if directive == "" then
                return directive_items("")
        end
        local items = clause_items(directive)
        if not has_clauses then
                vim.list_extend(items, directive_items(directive))
        end
        return items
end

local source = {}

function source.new()
        return setmetatable({}, { __index = source })
end

function source:enabled()
        return vim.bo.filetype == "c" or vim.bo.filetype == "cpp"
end

function source:get_trigger_characters()
        return source.on_pragma_line() and { " ", "(", ":" } or {}
end

function source:get_completions(ctx, callback)
        local before = ctx.line:sub(1, ctx.cursor[2])
        callback({ items = items_for(before), is_incomplete_forward = false, is_incomplete_backward = false })
end

-- True when the cursor line is a `#pragma` in C/C++; only there are the trigger
-- characters above active and space unblocked (see blink.lua).
function source.on_pragma_line()
        local ft = vim.bo.filetype
        return (ft == "c" or ft == "cpp") and vim.api.nvim_get_current_line():match("^%s*#%s*pragma") ~= nil
end

return source
