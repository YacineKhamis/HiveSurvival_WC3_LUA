if Debug then Debug.beginFile 'TotalInitialization' end

---Calls the user's initialization function during the map's loading process.
OnInit = {}

Require = {}

do
    local library = {}

    local _G, rawget, insert = _G, rawget, table.insert
    local initFuncQueue = {}

    local function runInitializers(name, continue)
        if initFuncQueue[name] then
            for _,func in ipairs(initFuncQueue[name]) do
                coroutine.wrap(func)(Require)
            end
            initFuncQueue[name] = nil
        end
        if library then
            library:resume()
        end
        if continue then
            continue()
        end
    end

    local function initEverything()
        local function hook(hookName, continue)
            local hookedFunc = rawget(_G, hookName)
            if hookedFunc then
                rawset(_G, hookName,
                    function()
                        hookedFunc()
                        runInitializers(hookName, continue)
                    end
                )
            else
                runInitializers(hookName, continue)
            end
        end

        hook('InitGlobals',
            function()
                hook('InitCustomTriggers',
                    function()
                        hook('RunInitializationTriggers')
                    end
                )
            end
        )

        hook('MarkGameStarted',
            function()
                if library then
                    for _,func in ipairs(library.queuedInitializerList) do
                        func(nil, true)
                    end
                    for _,func in pairs(library.yieldedModuleMatrix) do
                        func(true)
                    end
                end
                OnInit = nil
                Require = nil
            end
        )
    end

    local function addUserFunc(initName, libraryName, func, debugLineNum, incDebugLevel)
        if not func then
            func = libraryName
        else
            assert(type(libraryName) == 'string')
            if debugLineNum and Debug then
                Debug.beginFile(libraryName, incDebugLevel and 3 or 2)
                Debug.data.sourceMap[#Debug.data.sourceMap].lastLine = debugLineNum
            end
            if library then
                func = library:create(libraryName, func)
            end
        end
        assert(type(func) == 'function')

        initFuncQueue[initName] = initFuncQueue[initName] or {}
        insert(initFuncQueue[initName], func)

        if initName == 'root' or initName == 'module' then
            runInitializers(initName)
        end
    end

    local function createInit(name)
        return function(libraryName, userInitFunc, debugLineNum)
            addUserFunc(name, libraryName, userInitFunc, debugLineNum)
        end
    end

    OnInit.global = createInit 'InitGlobals'
    OnInit.trig = createInit 'InitCustomTriggers'
    OnInit.map = createInit 'RunInitializationTriggers'
    OnInit.final = createInit 'MarkGameStarted'

    do
        local function __call(self, libraryNameOrInitFunc, userInitFunc, debugLineNum)
            if userInitFunc or type(libraryNameOrInitFunc) == 'function' then
                addUserFunc('InitGlobals', libraryNameOrInitFunc, userInitFunc, debugLineNum, true)
            elseif library then
                library:declare(libraryNameOrInitFunc)
            else
                error("Bad OnInit args: "..tostring(libraryNameOrInitFunc))
            end
        end
        setmetatable(OnInit, { __call = __call })
    end

    do
        local gmt = getmetatable(_G) or getmetatable(setmetatable(_G, {}))
        local rawIndex = gmt.__newindex or rawset

        local function hookMainAndConfig(_G, key, fnOrDiscard)
            if key == 'main' or key == 'config' then
                if key == 'main' then
                    runInitializers 'root'
                end
                rawIndex(_G, key, function()
                    if key == 'config' then
                        fnOrDiscard()
                    elseif gmt.__newindex == hookMainAndConfig then
                        gmt.__newindex = rawIndex
                    end
                    runInitializers(key)
                    if key == 'main' then
                        fnOrDiscard()
                    end
                end)
            else
                rawIndex(_G, key, fnOrDiscard)
            end
        end

        gmt.__newindex = hookMainAndConfig
        OnInit.root = createInit 'root'
        OnInit.config = createInit 'config'
        OnInit.main = createInit 'main'
    end

    if library then
        library.queuedInitializerList = {}
        library.customDeclarationList = {}
        library.yieldedModuleMatrix = {}
        library.moduleValueMatrix = {}

        function library:pack(name, ...)
            self.moduleValueMatrix[name] = table.pack(...)
        end

        function library:resume()
            if self.queuedInitializerList[1] then
                local continue, tempQueue, forceOptional

                ::initLibraries::
                repeat
                    continue = false
                    self.queuedInitializerList, tempQueue = {}, self.queuedInitializerList

                    for _,func in ipairs(tempQueue) do
                        if func(forceOptional) then
                            continue = true
                        else
                            insert(self.queuedInitializerList, func)
                        end
                    end
                until not continue or not self.queuedInitializerList[1]

                if self.customDeclarationList[1] then
                    self.customDeclarationList, tempQueue = {}, self.customDeclarationList
                    for _,func in ipairs(tempQueue) do
                        func()
                    end
                elseif not forceOptional then
                    forceOptional = true
                else
                    return
                end
                goto initLibraries
            end
        end

        local function declareName(name, initialValue)
            assert(type(name) == 'string')
            assert(library.moduleValueMatrix[name] == nil)
            library.moduleValueMatrix[name] = initialValue and { true, n = 1 }
        end

        function library:create(name, userFunc)
            assert(type(userFunc) == 'function')
            declareName(name, false)
            return function()
                self:pack(name, userFunc(Require))
                if self.moduleValueMatrix[name].n == 0 then
                    self:pack(name, true)
                end
            end
        end

        function library:declare(name)
            declareName(name, true)
            local co = coroutine.running()
            insert(self.customDeclarationList,
                function()
                    coroutine.resume(co)
                end
            )
            coroutine.yield()
        end

        local function processRequirement(optional, requirement, explicitSource)
            if type(optional) == 'string' then
                optional, requirement, explicitSource = true, optional, requirement
            else
                optional = false
            end
            local source = explicitSource or _G

            assert(type(source)=='table')
            assert(type(requirement)=='string')

            ::reindex::
            local subSource, subReq = requirement:match("([\x25w_]+)\x25.(.+)")
            if subSource and subReq then
                source, requirement = processRequirement(subSource, source), subReq

                if type(source)=='table' then
                    explicitSource = source
                    goto reindex
                else
                    return
                end
            end

            local function loadRequirement(unpack)
                local package = rawget(source, requirement)
                if not package and not explicitSource then
                    if library.yieldedModuleMatrix[requirement] then
                        library.yieldedModuleMatrix[requirement]()
                    end
                    package = library.moduleValueMatrix[requirement]
                    if unpack and type(package)=='table' then
                        return table.unpack(package, 1, package.n)
                    end
                end
                return package
            end

            local co, loaded

            local function checkReqs(forceOptional, printErrors)
                if not loaded then
                    loaded = loadRequirement()
                    loaded = loaded or optional and (loaded==nil or forceOptional)
                    if loaded then
                        if co then coroutine.resume(co) end
                        return loaded
                    elseif printErrors then
                        coroutine.resume(co, true)
                    end
                end
            end

            if not checkReqs() then
                co = coroutine.running()
                insert(library.queuedInitializerList, checkReqs)
                if coroutine.yield() then
                    error("Missing Requirement: "..requirement)
                end
            end

            return loadRequirement(true)
        end

        function Require.strict(name, explicitSource)
            return processRequirement(nil, name, explicitSource)
        end

        setmetatable(Require, {
            __call = processRequirement,
            __index = function()
                return processRequirement
            end
        })

        local module = createInit 'module'

        OnInit.module = function(name, func, debugLineNum)
            if func then
                local userFunc = func
                func = function(require)
                    local co = coroutine.running()

                    library.yieldedModuleMatrix[name] = function(failure)
                        library.yieldedModuleMatrix[name] = nil
                        coroutine.resume(co, failure)
                    end

                    if coroutine.yield() then
                        error("Module declared but not required: "..name)
                    end

                    return userFunc(require)
                end
            end
            module(name, func, debugLineNum)
        end
    end

    initEverything()
end

if Debug then Debug.endFile() end
