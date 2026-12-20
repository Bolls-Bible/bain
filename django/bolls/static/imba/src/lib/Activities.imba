import Color from "colorjs.io"

import readingHistory from './ReadingHistory'
import { hasTouchEvents } from '../constants'

import { getBookName } from '../utils'

import pageSearch from './PageSearch'
import parallelReader from './ParallelReader'
import reader from './Reader'
import dictionary from './Dictionary'
import search from './Search'
import notifications from './Notifications'
import user from './User'
import theme from './Theme'
import customTheme from './CustomTheme'
import settings from './Settings'

import type { CopyObject, Verse } from './types'

class Activities 
	show_accents = no
	show_themes = no
	show_fonts = no
	show_languages = no
	show_dictionaries = no
	show_filters = no
	show_sharing = no
	show_comparison_options = no
	show_dictionary_downloads = no
	show_bookmarks = no
	show_add_bookmark = no
	show_color_picker = no
	unfold_translations_list = no

	blockInScroll = null
	scrollLockTimeout = null
	menuIconsTransform = 0

	booksDrawerOffset = -300
	settingsDrawerOffset = -300
	bottomDrawerOffset = 0

	@observable selectedVerses\number[] = []
	@observable selectedVersesPKs\number[] = []
	selectedParallel = undefined
	selectedCategories = []

	activeModal = ''
	activeVerseAction = ''
	highlight_color\string = ''

	note = ''
	newCategoryName = ''

	@observable activeParallelAtBooksDrawer = no

	# Clean all the variables in order to free space around the text
	@action def cleanUp { onPopState } = {}
		if activeModal == 'theme'
			if theme.theme != 'custom'
				customTheme.cleanUpCustomTheme!
			if #hadTransitionsEnabled
				document.documentElement.dataset.transitions = 'true'

		# If user write a note then instead of clearing everything just hide the note panel.
		if activeModal == "notes"
			activeModal = ''
			return

		if (activeModal or (selectedVerses.length > 0 && selectedParallel === reader.me)) and not onPopState
			window.history.back()

		show_accents = no
		show_themes = no
		show_fonts = no
		show_languages = no
		show_dictionaries = no
		show_filters = no
		show_sharing = no
		show_bookmarks = no
		show_comparison_options = no
		show_color_picker = no

		booksDrawerOffset = -300
		settingsDrawerOffset = -300

		dictionary.tooltip = null
		dictionary.loading = no
		dictionary.definitions = []

		selectedVerses = []
		selectedVersesPKs = []
		selectedParallel = undefined
		selectedCategories = []

		reader.show_verse_picker = no
		parallelReader.show_verse_picker = no

		if search.inputElement
			search.inputElement.blur()

		# unless the user is typing something focus the reader in order to enable arrow navigation on the text
		unless pageSearch.on 
			# focus on #main-reader
			document.querySelector('#main-reader')..focus!
			window.getSelection().removeAllRanges()
		if pageSearch.on || activeModal
			pageSearch.on  = no
			pageSearch.matches = []
			pageSearch.rects = []

		activeModal = ''
		activeVerseAction = ''
		selectedParallel = undefined
		imba.commit!


	def toggleBooksMenu parallel
		if booksDrawerOffset
			if !settingsDrawerOffset && hasTouchEvents
				return cleanUp!
			booksDrawerOffset = 0
		else
			imba.commit!.then do
				booksDrawerOffset = -300
				imba.commit!
		if typeof parallel == 'boolean'
			activeParallelAtBooksDrawer = parallel

	def toggleSettingsMenu
		if settingsDrawerOffset
			if !booksDrawerOffset && hasTouchEvents
				return cleanUp!
			settingsDrawerOffset = 0
		else
			imba.commit!.then do
				settingsDrawerOffset = -300
				imba.commit!

	def showTranslationsList
		unfold_translations_list = yes
		toggleSettingsMenu!
		booksDrawerOffset = 0

	def openModal modal_name\string
		if activeModal !== modal_name
			activeModal = modal_name
			window.history.pushState({}, modal_name)

	@action def showHelp
		cleanUp!
		openModal 'help'

	@action def showSupport
		cleanUp!
		openModal 'support'

	@action def showFonts
		cleanUp!
		openModal 'font'

	@action def showHistory
		cleanUp!
		readingHistory.syncHistory!
		openModal 'history'

	@action def showSearch
		cleanUp!
		openModal 'search'
		search.generateSuggestions!
		setTimeout(&, 300) do
			if search.inputElement
				search.inputElement.focus!

	@action def openCustomTheme
		cleanUp!
		openModal 'theme'
		#hadTransitionsEnabled = theme.transitions
		document.documentElement.dataset.transitions = 'false'

	@action def toggleDownloads
		cleanUp!
		openModal 'downloads'
		show_dictionary_downloads = no
	
	def getSelectedVersesRange verses\number[]
		let range = ''
		for id, key in verses.sort(do |a, b| return a - b)
			if id == verses[key - 1] + 1
				if id == verses[key+1] - 1
					continue
				else range += '-' + id
			else
				unless key
					range += id
				else range += ',' + id
		return range

	def getSelectedVersesTitle translation\string, book\number, chapter\number, verses\number[]
		return getBookName(translation, book) + ' ' + chapter + ':' + getSelectedVersesRange(verses)

	@computed get selectedVersesTitle
		if selectedParallel == 'main'
			return getSelectedVersesTitle(reader.translation, reader.book, reader.chapter, selectedVerses) + ' ' + reader.translation
		return
			getSelectedVersesTitle(parallelReader.translation, parallelReader.book, parallelReader.chapter, selectedVerses) + ' ' + parallelReader.translation

	def compareVersesTitle versesToCompare
		return getSelectedVersesTitle(reader.translation, reader.book, reader.chapter, versesToCompare) + ' ' + reader.translation

	get randomColor
		const randomL = Math.random() * 0.6 + 0.2 # Range [0.2, 0.8]
		const randomC = Math.random() * 0.25 + 0.05 # Range [0.05, 0.3]
		const randomH = Math.random() * 360 # Range [0, 360)
		const randomColor = new Color('oklch', [randomL, randomC, randomH])
		return randomColor.to('hsl').toString()

	def changeHighlightColor color\string
		# get tag with title = color
		let colorBulb = document.querySelector('li.color-option[title="' + color + '"]')
		unless colorBulb
			console.warn('Color bulb not found for color: ' + color)
			return
		const computedStyle = window.getComputedStyle(colorBulb)
		const backgroundColor = computedStyle.getPropertyValue('background-color');

		highlight_color = backgroundColor

	def setHighlightColor event
		if event.detail
			highlight_color = event.detail
	
	def cleanUpCopyText text\string = ''
		let res = text.trim()
		if !settings.verse_commentary
			# remove <sup> tags with their content
			res = res.replace(/<sup>.*?<\/sup>/gi, '')
		# Remove all HTML tags and <s> tags
		return res.replace(/<s>\w+<\/s>/gi, '').replace(/<[^>]*>/gi, '')

	def cleanUpCopyTexts texts\string[]
		return cleanUpCopyText(texts.join(' '))

	get copyObject\CopyObject
		const selectedReader = selectedParallel == reader.me ? reader : parallelReader
		let verses = []
		let texts = []
		for verse in selectedReader.verses
			if selectedVersesPKs.find(do |element| return element == verse.pk)
				texts.push(verse.text)
				verses.push(verse.verse)
		return {
			title: selectedReader.selectedVersesTitle,
			text: cleanUpCopyTexts(texts),
			verses: verses,
			translation: selectedReader.translation,
			book: selectedReader.book,
			chapter: selectedReader.chapter
		}

	def fallbackCopyTextToClipboard text\string
		let textArea = document.createElement("textarea")
		textArea.value = text
		textArea.style.top = "0"
		textArea.style.left = "0"
		textArea.style.position = "fixed"

		document.body.appendChild(textArea)
		textArea.focus()
		textArea.select()

		try
			let successful = document.execCommand('copy')
			let msg = successful ? 'successful' : 'unsuccessful'
			console.log('Fallback: Copying text command was ' + msg)
		catch err
			console.error('Fallback: Oops, unable to copy', err)

		document.body.removeChild(textArea)
		notifications.push('copied')


	def copyTextToClipboard text\string
		if !window.navigator.clipboard
			fallbackCopyTextToClipboard(text)
			return
		window.navigator.clipboard.writeText(text).catch(do |err|
			console.error('Async: Could not copy text: ', err)
			fallbackCopyTextToClipboard(text)
		)
		notifications.push('copied')

	# returns a string with the range of verses in format 1-3 or 1
	def versesRange verses\number[]
		verses.length > 1 ? (verses.sort(do |a, b| return a - b)[0] + '-' + verses.sort(do |a, b| return b - a)[0]) : verses[0]

	def copyWithoutLink 
		copyTextToClipboard
			'"' + copyObject.text + ' (' + copyObject.title + ', ' + copyObject.translation + ')"'
		cleanUp!

	def copyWithLink copy\CopyObject
		copyTextToClipboard
			'"' + cleanUpCopyText(copy.text) + ' (' + copy.title + ', ' + copy.translation + ')"\n\n' + "https://bolls.life" + '/'+ copy.translation + '/' + copy.book + '/' + copy.chapter + '/' + versesRange(copy.verses) + '/'

	def copyWithInternationalLink
		copyTextToClipboard
			'"' + copyObject.text + ' (' + copyObject.title + ', ' + copyObject.translation + ')"\n\n' + "https://bolls.life/international" + '/'+ copyObject.translation + '/' + copyObject.book + '/' + copyObject.chapter + '/' + versesRange(copyObject.verses) + '/'
		cleanUp!


	def copyToClipboardFromSearch copy\Verse
		copyWithLink {
			text: cleanUpCopyTexts([copy.text]),
			translation: copy.translation,
			book: copy.book,
			chapter: copy.chapter,
			verses: [copy.verse],
			title: getSelectedVersesTitle(copy.translation, copy.book, copy.chapter, [copy.verse])
		}

	def toggleBookmarks
		show_bookmarks = !show_bookmarks

	def addNewCategory
		if user.categories.includes(newCategoryName) || selectedCategories.includes(newCategoryName)
			notifications.push('category_exists')
			return
		if newCategoryName
			selectedCategories.push(newCategoryName)
		newCategoryName = ""
		show_add_bookmark = no
		show_bookmarks = no

	def addCategoryToSelected category\string
		if selectedCategories.includes(category)
			selectedCategories = selectedCategories.filter(do |element| return element != category)
		else
			selectedCategories.push(category)

	def saveBookmark
		if selectedParallel == 'main'
			reader.saveBookmark!
		else
			parallelReader.saveBookmark!


const activities = new Activities()

export default activities
