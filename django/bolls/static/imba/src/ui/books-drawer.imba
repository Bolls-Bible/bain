import languages from '../data/languages.json'
import ALL_BOOKS from '../data/translations_books.json'

import * as ICONS from 'imba-phosphor-icons'

tag books-drawer < nav
	unfoldedLanguage = ''
	unfoldedBook = reader.book

	@computed get activeTranslation
		if activities.activeParallelAtBooksDrawer && parallelReader.enabled
			return parallelReader.translation
		return reader.translation || 'YLT'

	@computed get books
		unless ALL_BOOKS[activeTranslation]
			console.log "Active Translation {activeTranslation} not found in ALL_BOOKS, defaulting to YLT"
			return ALL_BOOKS['YLT']
		let orderBy = settings.chronorder ? 'chronorder' : 'bookid'
		return ALL_BOOKS[activeTranslation].sort(do(a, b) return a[orderBy] - b[orderBy])

	@computed get activeLanguage
		return languages.find(do(lang)
			return lang.translations.find(do|translation| translation.short_name == activeTranslation)
		)..language

	@computed get activeBook
		if activeTranslation == parallelReader.translation
			unfoldedBook = parallelReader.book
			return parallelReader.book
		unfoldedBook = reader.book
		return reader.book

	@computed get activeChapter
		if activeTranslation == parallelReader.translation
			return parallelReader.chapter
		return reader.chapter

	def isCurrentTranslation translation\string
		if parallelReader.enabled
			if activeTranslation == parallelReader.translation
				return translation == parallelReader.translation
			else
				return translation == reader.translation
		else
			return translation == reader.translation

	def setActiveTranslation parallel\boolean
		activities.activeParallelAtBooksDrawer = parallel

	@action def swapTranslations
		let main_translation = reader.translation
		let main_book = reader.book
		let main_chapter = reader.chapter
		
		reader.translation = parallelReader.translation
		reader.book = parallelReader.book
		reader.chapter = parallelReader.chapter

		parallelReader.translation = main_translation
		parallelReader.book = main_book
		parallelReader.chapter = main_chapter

		reader.fetchVerses!
		parallelReader.fetchVerses!
	
	def toggleChronorder
		settings.chronorder = !settings.chronorder

	def toggleLanguageTranslations language\string
		if language != unfoldedLanguage
			unfoldedLanguage = language
		else unfoldedLanguage = ''

	def toggleTranslationFavor translation_short_name\string
		if translation_short_name in settings.favoriteTranslations
			settings.favoriteTranslations.splice(settings.favoriteTranslations.indexOf(translation_short_name), 1)
		else
			settings.favoriteTranslations.push(translation_short_name)
		settings.saveFavoriteTranslations()

	@action def changeTranslation translation\string
		if parallelReader.enabled && activeTranslation == parallelReader.translation
			unless ALL_BOOKS[translation].find(do |element| return element.bookid == parallelReader.book)
				parallelReader.book = ALL_BOOKS[translation][0].bookid
				parallelReader.chapter = 1
			parallelReader.translation = translation
			parallelReader.fetchVerses!
		else
			unless ALL_BOOKS[translation].find(do |element| return element.bookid == reader.book)
				reader.book = ALL_BOOKS[translation][0].bookid
				reader.chapter = 1
			reader.translation = translation
			reader.fetchVerses!
		activities.unfold_translations_list = no

	@action def goToChapter bookid\number, chapter\number
		if parallelReader.enabled && activeTranslation == parallelReader.translation
			parallelReader.book = bookid
			parallelReader.chapter = chapter
			parallelReader.fetchVerses!
		else
			reader.book = bookid
			reader.chapter = chapter
			reader.fetchVerses!

	<self [left@important: 0 pos:static]=settings.lock_books_menu>
		<header>
			if parallelReader.enabled
				<[d:flex mih:2.25rem]>
					<button.btn title=translationFullName(reader.translation) .active=(activeTranslation == reader.translation) @click=setActiveTranslation(no)> reader.translation
					<button.btn [fw:black w:40%] @click=swapTranslations title=t.swap_parallels> "⇄"
					<button.btn title=translationFullName(parallelReader.translation) .active=(activeTranslation == parallelReader.translation) @click=setActiveTranslation(yes)> parallelReader.translation
			<[d:flex jc:space-between ai:center cursor:pointer padding-inline:0.5rem]>
				<svg src=ICONS.HOURGLASS
					[transform:rotate({63 * (1 - +settings.chronorder)}deg)]
					@click=toggleChronorder>
						<title> t.chronological_order
				<button.btn title=t.change_translation @click=(activities.unfold_translations_list = !activities.unfold_translations_list)>
					activeTranslation
					<svg[min-width:1rem h:1.1em mb:-0.2em transform:rotate({180 * +activities.unfold_translations_list}deg)] src=ICONS.CARET_DOWN area-hidden=true>
				if vault.available
					<svg src=ICONS.DOWNLOAD_SIMPLE role="button" @click=activities.toggleDownloads>
						<title> t.downloads

		if activities.unfold_translations_list
			<div[h:auto max-height:100% @off:0px o@off:0 ofy:scroll @off:hidden -webkit-overflow-scrolling:touch pb:8rem @off:0 y@off:-1rem] ease>
				if settings.favoriteTranslations.length
					<[d:flex flw:wrap ai:center p:0.5rem]>
						<svg src=ICONS.HEART [size:1em stroke:$c fill:currentColor]>
						for favorite in settings.favoriteTranslations
							<span.li [w:auto p:0 .5rem @lt-sm:.5rem] @click=changeTranslation(favorite)> favorite
				for language in languages
					<section key=language.language>
						<p.li .active=(language.language == activeLanguage) @click=toggleLanguageTranslations(language.language)>
							language.language
							<svg[min-width:1rem h:1.1em ml:auto mb:-0.2em transform:rotate({180 * +(language.language == unfoldedLanguage)}deg)] src=ICONS.CARET_DOWN aria-hidden=true>
						if language.language == unfoldedLanguage
							<ul [o@off:0 m:0 0 1rem @off:-1.5rem 0 1.5rem transition-timing-function:quad h@off:0px of:hidden] dir="auto" ease>
								for translation in language.translations
									if window.navigator.onLine || vault.downloaded_translations.indexOf(translation.short_name) != -1
										<li.li .active=(translation.short_name == activeTranslation) [d:flex] [text-decoration:line-through]=translation.ablated>
											<span @click=changeTranslation(translation.short_name)>
												<b> translation.short_name
												', '
												translation.full_name

											if translation.credit then <a[d:hcc p:.25rem] href=translation.source target="_blank">
												<svg src=ICONS.COPYRIGHT fill="white" [size:1.5em stroke:$c @hover:$acc-hover] title=translation.credit>

											unless translation.ablated then <[d:hcc p:.25rem] @click.prevent.stop=toggleTranslationFavor(translation.short_name)>
												<svg src=ICONS.HEART fill="white" [size:1.5em stroke:$c @hover:$acc-hover] .fill-svg=settings.favoriteTranslations.includes(translation.short_name)>

								if vault.downloaded_translations.length == 0 && !window.navigator.onLine
									<p.li> t["no_translation_downloaded"]
		else
			<ul[h:auto max-height:100% @off:0px o@off:0 ofy:scroll @off:hidden -webkit-overflow-scrolling:touch pb:8rem @off:0 y@off:-1rem] ease>
				for book, index in books
					<li key=book.bookid id="book-{book.bookid}">
						<p.li dir="auto" .active=(book.bookid == activeBook) @click=(unfoldedBook = book.bookid)> book.name
						if book.bookid == unfoldedBook
							<ul[o@off:0 m:0 0 1rem @off:-1.5rem 0 1.5rem transition-timing-function:quad h@off:0px of:hidden] dir="auto" ease>
								for i in [0 ... book.chapters]
									<li .active=(i + 1 == activeChapter && book.bookid == activeBook) @click=goToChapter(book.bookid, i+1)>
										css
											cursor:pointer
											d:inline-block ta:center
											c@hover:$acc-hover
											h:3.375rem w:20%
											fs:1.25rem pt:1rem
											pos:relative
										i+1
										if user.bookmarksMap[activeTranslation] and user.bookmarksMap[activeTranslation][book.bookid] and user.bookmarksMap[activeTranslation][book.bookid][i+1]
											<div[pos:absolute d:flex jc:center g:2px r:0 l:0 maw:100% flw:wrap mah:2rem of:hidden p:.25rem] aria-hidden=true>
												for color in user.bookmarksMap[activeTranslation][book.bookid][i+1]
													<span [bgc:{color} d:block s:0.375rem rd:50%]>

						if book.bookid == 39
							<pre[d:flex jc:center] aria-hidden=true>
								"≽^•⩊•^≼"
						if index == 65
							<pre[d:flex jc:center] aria-hidden=true>
								"-ˋˏ ༻⟡༺ ˎˊ-"

		if !activities.booksDrawerOffset and !settings.lock_books_menu
			<global @click.outside.capture.stop.prevent=activities.toggleBooksMenu>

	css
		d:vflex

	css
		.btn
			background-color: transparent
			border: none
			font-weight: bold
			text-align: center
			font-size: 1.25rem
			width: 100%
			color: inherit @hover:$acc-hover
			cursor: pointer

		header > div > svg
			s:2rem
			p:0.25rem
			c@hover:$acc-hover

		.li
			d:hss
			color:inherit
			background:inherit
			padding:0.75rem
			height:auto
			cursor:pointer
			width:100%
			fill:$c @hover:$acc-hover
			c@hover:$acc-hover
			font:inherit
			list-style:none

			span 
				flex: 1
	
		.active
			c:$acc
