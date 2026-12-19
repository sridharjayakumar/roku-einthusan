sub init()
    m.recentGroup = m.top.findNode("recentGroup")
    m.recentGrid = m.top.findNode("recentGrid")
    m.recentLoadingLabel = m.top.findNode("recentLoadingLabel")
    m.findMovieButton = m.top.findNode("findMovieButton")

    m.searchGroup = m.top.findNode("searchGroup")
    m.searchKeyboard = m.top.findNode("searchKeyboard")
    m.searchButton = m.top.findNode("searchButton")
    m.clearButton = m.top.findNode("clearButton")
    m.recentMoviesButton = m.top.findNode("recentMoviesButton")
    m.resultsGrid = m.top.findNode("resultsGrid")
    m.loadingLabel = m.top.findNode("loadingLabel")
    m.noResultsLabel = m.top.findNode("noResultsLabel")

    m.titleLabel = m.top.findNode("titleLabel")
    m.continueGroup = m.top.findNode("continueGroup")
    m.continueGrid = m.top.findNode("continueGrid")

    m.recentGrid.observeField("itemSelected", "onRecentSelected")
    m.findMovieButton.observeField("buttonSelected", "onFindMoviePressed")
    m.searchButton.observeField("buttonSelected", "onSearchPressed")
    m.clearButton.observeField("buttonSelected", "onClearPressed")
    m.recentMoviesButton.observeField("buttonSelected", "onRecentMoviesPressed")
    m.resultsGrid.observeField("itemSelected", "onResultSelected")
    m.continueGrid.observeField("itemSelected", "onContinueSelected")
    m.top.observeField("focusedChild", "onFocusChanged")

    m.viewMode = "recent"
    m.currentLang = "tamil"
    m.lastQuery = ""
    m.recentContent = invalid
end sub

sub onFocusChanged()
    if m.top.isInFocusChain()
        if m.viewMode = "recent"
            if not m.recentGrid.hasFocus() and not m.findMovieButton.hasFocus() and not m.continueGrid.hasFocus()
                if m.recentGrid.content <> invalid and m.recentGrid.content.getChildCount() > 0
                    m.recentGrid.setFocus(true)
                else
                    m.findMovieButton.setFocus(true)
                end if
            end if
        else
            if not m.searchKeyboard.isInFocusChain() and not m.searchButton.hasFocus() and not m.clearButton.hasFocus() and not m.recentMoviesButton.hasFocus() and not m.resultsGrid.hasFocus() and not m.continueGrid.hasFocus()
                m.searchKeyboard.setFocus(true)
            end if
        end if
    end if
end sub

sub onLangSet()
    lang = m.top.selectedLang
    if lang <> ""
        m.currentLang = lang
        m.recentContent = invalid
        m.recentGrid.content = invalid
        m.searchKeyboard.text = ""
        m.resultsGrid.visible = false
        m.resultsGrid.content = invalid
        m.noResultsLabel.visible = false
        m.loadingLabel.visible = false

        showRecentView()
        loadRecentMovies()
        loadContinueWatching()
    end if
end sub

sub showRecentView()
    m.viewMode = "recent"
    langTitle = UCase(Left(m.currentLang, 1)) + Mid(m.currentLang, 2)
    m.titleLabel.text = langTitle + " - Recent Movies"

    m.recentGroup.visible = true
    m.findMovieButton.visible = true

    m.searchGroup.visible = false

    m.continueGroup.translation = [80, 700]

    if m.recentGrid.content <> invalid and m.recentGrid.content.getChildCount() > 0
        m.recentGrid.setFocus(true)
    else
        m.findMovieButton.setFocus(true)
    end if
end sub

sub showSearchView()
    m.viewMode = "search"
    langTitle = UCase(Left(m.currentLang, 1)) + Mid(m.currentLang, 2)
    m.titleLabel.text = langTitle + " - Search"

    m.recentGroup.visible = false
    m.findMovieButton.visible = false

    m.searchGroup.visible = true

    m.continueGroup.translation = [80, 650]

    m.searchKeyboard.setFocus(true)
end sub

sub loadRecentMovies()
    m.recentLoadingLabel.visible = true
    url = m.top.serverUrl + "/recent/" + m.currentLang

    task = CreateObject("roSGNode", "HttpTask")
    task.observeField("response", "onRecentResponse")
    task.request = {
        url: url,
        method: "GET",
        token: m.top.sessionToken
    }
    task.control = "run"
end sub

sub onRecentResponse(event as Object)
    result = event.getData()
    m.recentLoadingLabel.visible = false

    if result.code <> 200
        return
    end if

    parsed = ParseJson(result.body)
    if parsed = invalid or parsed.movies = invalid or parsed.movies.count() = 0
        return
    end if

    content = CreateObject("roSGNode", "ContentNode")
    for each movie in parsed.movies
        item = content.createChild("ContentNode")
        item.title = movie.title
        item.HDPosterUrl = movie.poster
        item.description = movie.id
        if movie.year <> invalid
            item.shortDescriptionLine1 = movie.year
        end if
    end for

    m.recentContent = content
    m.recentGrid.content = content

    if m.viewMode = "recent"
        m.recentGrid.setFocus(true)
    end if
end sub

sub loadContinueWatching()
    playbackReg = CreateObject("roRegistrySection", "playback")
    watchReg = CreateObject("roRegistrySection", "watching")
    keys = playbackReg.GetKeyList()
    content = CreateObject("roSGNode", "ContentNode")

    for each movieId in keys
        position = Val(playbackReg.Read(movieId))
        if position > 30
            langKey = movieId + "_lang"
            if watchReg.Exists(langKey)
                lang = watchReg.Read(langKey)
                if lang = m.currentLang
                    movieTitle = ""
                    moviePoster = ""
                    if watchReg.Exists(movieId + "_title")
                        movieTitle = watchReg.Read(movieId + "_title")
                    end if
                    if watchReg.Exists(movieId + "_poster")
                        moviePoster = watchReg.Read(movieId + "_poster")
                    end if
                    item = content.createChild("ContentNode")
                    item.title = movieTitle
                    item.HDPosterUrl = moviePoster
                    item.description = movieId
                end if
            end if
        end if
    end for

    if content.getChildCount() > 0
        m.continueGrid.content = content
        m.continueGroup.visible = true
    else
        m.continueGroup.visible = false
    end if
end sub

sub onRecentSelected()
    index = m.recentGrid.itemSelected
    content = m.recentGrid.content
    if content <> invalid and index >= 0 and index < content.getChildCount()
        item = content.getChild(index)
        m.top.movieSelected = item.description
    end if
end sub

sub onContinueSelected()
    index = m.continueGrid.itemSelected
    content = m.continueGrid.content
    if content <> invalid and index >= 0 and index < content.getChildCount()
        item = content.getChild(index)
        m.top.movieSelected = item.description
    end if
end sub

sub onFindMoviePressed()
    showSearchView()
end sub

sub onRecentMoviesPressed()
    showRecentView()
end sub

sub onClearPressed()
    m.searchKeyboard.text = ""
    m.resultsGrid.visible = false
    m.noResultsLabel.visible = false
    m.loadingLabel.visible = false
    loadContinueWatching()
    m.searchKeyboard.setFocus(true)
end sub

sub onSearchPressed()
    query = m.searchKeyboard.text
    if query = ""
        m.resultsGrid.visible = false
        m.noResultsLabel.visible = false
        loadContinueWatching()
        return
    end if

    m.lastQuery = query
    m.loadingLabel.visible = true
    m.noResultsLabel.visible = false
    m.resultsGrid.visible = false
    m.continueGroup.visible = false

    url = m.top.serverUrl + "/search?lang=" + m.currentLang + "&q=" + query.encodeUri()

    task = CreateObject("roSGNode", "HttpTask")
    task.observeField("response", "onSearchResponse")
    task.request = {
        url: url,
        method: "GET",
        token: m.top.sessionToken
    }
    task.control = "run"
end sub

sub onSearchResponse(event as Object)
    result = event.getData()
    m.loadingLabel.visible = false

    if result.code <> 200
        m.noResultsLabel.text = "No results found"
        m.noResultsLabel.visible = true
        loadContinueWatching()
        return
    end if

    parsed = ParseJson(result.body)
    if parsed = invalid or parsed.movies = invalid or parsed.movies.count() = 0
        m.noResultsLabel.text = "No results found"
        m.noResultsLabel.visible = true
        loadContinueWatching()
        return
    end if

    content = CreateObject("roSGNode", "ContentNode")
    for each movie in parsed.movies
        item = content.createChild("ContentNode")
        item.title = movie.title
        item.HDPosterUrl = movie.poster
        item.description = movie.id
        if movie.year <> invalid
            item.shortDescriptionLine1 = movie.year
        end if
    end for

    m.resultsGrid.content = content
    m.resultsGrid.visible = true
end sub

sub onResultSelected()
    index = m.resultsGrid.itemSelected
    content = m.resultsGrid.content
    if content <> invalid and index >= 0 and index < content.getChildCount()
        item = content.getChild(index)
        m.top.movieSelected = item.description
    end if
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    if m.viewMode = "recent"
        return handleRecentKey(key)
    else
        return handleSearchKey(key)
    end if
end function

function handleRecentKey(key as String) as Boolean
    if key = "down"
        if m.recentGrid.hasFocus()
            totalItems = 0
            if m.recentGrid.content <> invalid
                totalItems = m.recentGrid.content.getChildCount()
            end if
            numCols = m.recentGrid.numColumns
            lastRowStart = 0
            if totalItems > numCols
                lastRowStart = Int((totalItems - 1) / numCols) * numCols
            end if
            if m.recentGrid.itemFocused >= lastRowStart
                if m.continueGroup.visible
                    m.continueGrid.setFocus(true)
                else
                    m.findMovieButton.setFocus(true)
                end if
                return true
            end if
        else if m.continueGrid.hasFocus()
            m.findMovieButton.setFocus(true)
            return true
        end if
    else if key = "up"
        if m.findMovieButton.hasFocus()
            if m.continueGroup.visible
                m.continueGrid.setFocus(true)
            else if m.recentGrid.content <> invalid and m.recentGrid.content.getChildCount() > 0
                m.recentGrid.setFocus(true)
            end if
            return true
        else if m.continueGrid.hasFocus()
            if m.recentGrid.content <> invalid and m.recentGrid.content.getChildCount() > 0
                m.recentGrid.setFocus(true)
            end if
            return true
        end if
    else if key = "right"
        ' Grids only bubble "right" when already on their last column
        if m.recentGrid.hasFocus() or m.continueGrid.hasFocus()
            m.findMovieButton.setFocus(true)
            return true
        end if
    else if key = "left"
        if m.findMovieButton.hasFocus()
            if m.continueGroup.visible
                m.continueGrid.setFocus(true)
            else if m.recentGrid.content <> invalid and m.recentGrid.content.getChildCount() > 0
                m.recentGrid.setFocus(true)
            end if
            return true
        end if
    end if
    return false
end function

function handleSearchKey(key as String) as Boolean
    if key = "play"
        onSearchPressed()
        return true
    else if key = "down"
        if m.searchKeyboard.isInFocusChain()
            m.searchButton.setFocus(true)
            return true
        else if m.searchButton.hasFocus()
            m.clearButton.setFocus(true)
            return true
        else if m.clearButton.hasFocus()
            m.recentMoviesButton.setFocus(true)
            return true
        else if m.recentMoviesButton.hasFocus()
            if m.resultsGrid.visible
                m.resultsGrid.setFocus(true)
                return true
            else if m.continueGroup.visible
                m.continueGrid.setFocus(true)
                return true
            end if
        end if
    else if key = "up"
        if m.continueGrid.hasFocus()
            m.recentMoviesButton.setFocus(true)
            return true
        else if m.resultsGrid.hasFocus()
            m.recentMoviesButton.setFocus(true)
            return true
        else if m.recentMoviesButton.hasFocus()
            m.clearButton.setFocus(true)
            return true
        else if m.clearButton.hasFocus()
            m.searchButton.setFocus(true)
            return true
        else if m.searchButton.hasFocus()
            m.searchKeyboard.setFocus(true)
            return true
        end if
    end if
    return false
end function
