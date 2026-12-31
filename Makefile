VENV := .venv
PYTHON := $(VENV)/bin/python
BUILD := .build

BLOG_DJ := $(wildcard content/blog/*.dj)
BLOG_HTML := $(patsubst content/%.dj,$(BUILD)/%.html,$(BLOG_DJ))

# The same posts as plain HTML, for the feeds
FEED_HTML := $(patsubst content/blog/%.dj,$(BUILD)/feed/%.html,$(BLOG_DJ))

ALL_HTML := $(BLOG_HTML) $(FEED_HTML) $(BUILD)/about.html $(BUILD)/cv.html $(BUILD)/index.html
# A link preview card for every page, at .build/og/<path of the page>.png
CARDS := $(patsubst content/%.dj,$(BUILD)/og/%.png,$(wildcard content/*.dj) $(BLOG_DJ))
CV_PDF := $(BUILD)/cv.pdf
CV_LASTMOD := $(shell awk '/^lastmod:/ { print $$2; exit }' content/cv.dj)

PANDOC_VERSION := 3.10.2
PANDOC_SHA256 := c7edd535941c48be6a362081a748272837de81ae11777202d9c341d3d8261c9a
# The pandoc on the PATH only if it reads djot (3.1.12 and later)
PANDOC_BIN := $(shell p=$$(command -v pandoc) && $$p --list-input-formats | grep -qx djot \
  && echo $$p || echo $(BUILD)/bin/pandoc)
PANDOC := $(PANDOC_BIN) -f djot -t html
# For the posts and their feeds, captions first as it reads more djot
POST_FILTERS := pandoc/captions.lua pandoc/apostrophes.lua
POST_OPTS := $(POST_FILTERS:%=--lua-filter=%)
BLOG_OPTS := --toc -s --template=pandoc/template.html \
  $(POST_OPTS) --lua-filter=pandoc/blog.lua
# DOMAIN in build.py is the same
BLOG_URL := https://smallwat3r.com/blog
FEED_OPTS := $(POST_OPTS) --lua-filter=pandoc/feed.lua

TYPST_VERSION := 0.15.1
TYPST_TARGET := typst-x86_64-unknown-linux-musl
TYPST_SHA256 := a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c
TYPST_BIN := $(shell command -v typst || echo $(BUILD)/bin/typst)

INTER_VERSION := 4.1
INTER_SHA256 := 9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e
FONTS := $(BUILD)/fonts

# The release static/fonts is subset from, Typst cannot read those woff2 files
LITERATA_VERSION := 3.103
LITERATA_SHA256_Regular := 0390890de9bb9d5862a6ba4125b82c61792ccc3d66b63e73eee75c1a16fcd208
LITERATA_SHA256_Italic := 198f70cc9a17bab578553fa274b81984d58c440efe26bc06f1d841c194b6691a
LITERATA_SHA256_SemiBold := ee8f9413ebc974e1c1cfc76f6bdb9d08ddaadc66eeddd7320a65f8c581284d6d
LITERATA := $(patsubst %,$(FONTS)/Literata-%.ttf,Regular Italic SemiBold)

# For make serve
PORT ?= 8000

.PHONY: all build serve clean

# Lets a post depend on its own images, $$* being its slug
.SECONDEXPANSION:

# Extract body after frontmatter (print before counting, so body '---' lines survive)
define frontmatter
@mkdir -p $(dir $@)
@awk 'n>=2; /^---$$/{n++}' $<
endef

all: build

# .venv/bin/python links to python3, so a new Python version needs its own install
PY_VERSION := $(shell python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')
VENV_STAMP := $(VENV)/.deps-$(PY_VERSION)

# tzdata, for build images without a system time zone database
$(VENV_STAMP): Makefile
	$(PYTHON) -c 'import jinja2, tzdata' 2>/dev/null \
	  || { python3 -m venv $(VENV) && $(PYTHON) -m pip install -q jinja2 tzdata; }
	touch $@

# Cloudflare's build image has no pandoc, grab the static binary
$(BUILD)/bin/pandoc:
	mkdir -p $(dir $@)
	curl -fsSL -o $(BUILD)/pandoc.tar.gz \
	  https://github.com/jgm/pandoc/releases/download/$(PANDOC_VERSION)/pandoc-$(PANDOC_VERSION)-linux-amd64.tar.gz
	echo "$(PANDOC_SHA256)  $(BUILD)/pandoc.tar.gz" | sha256sum -c --quiet
	tar xzf $(BUILD)/pandoc.tar.gz -C $(dir $@) --strip-components=2 --wildcards '*/bin/pandoc'
	rm $(BUILD)/pandoc.tar.gz

# Same for typst, the static musl build runs on any x86_64 Linux
$(BUILD)/bin/typst:
	mkdir -p $(dir $@)
	curl -fsSL -o $(BUILD)/typst.tar.xz \
	  https://github.com/typst/typst/releases/download/v$(TYPST_VERSION)/$(TYPST_TARGET).tar.xz
	echo "$(TYPST_SHA256)  $(BUILD)/typst.tar.xz" | sha256sum -c --quiet
	tar xJf $(BUILD)/typst.tar.xz -C $(dir $@) --strip-components=1 $(TYPST_TARGET)/typst
	rm $(BUILD)/typst.tar.xz

# Inter, for the link preview cards
$(FONTS)/Inter-Regular.ttf: extract_fonts.py
	mkdir -p $(dir $@)
	curl -fsSL -o $(BUILD)/inter.zip \
	  https://github.com/rsms/inter/releases/download/v$(INTER_VERSION)/Inter-$(INTER_VERSION).zip
	python3 extract_fonts.py $(BUILD)/inter.zip $(INTER_SHA256) $(FONTS)
	rm $(BUILD)/inter.zip

# Literata, for the CV PDF
$(FONTS)/Literata-%.ttf:
	mkdir -p $(dir $@)
	curl -fsSL -o $@.tmp \
	  https://github.com/googlefonts/literata/raw/$(LITERATA_VERSION)/fonts/ttf/$(notdir $@)
	echo "$(LITERATA_SHA256_$*)  $@.tmp" | sha256sum -c --quiet
	mv $@.tmp $@

$(BUILD)/blog/%.html: content/blog/%.dj pandoc/template.html pandoc/blog.lua \
  $(POST_FILTERS) $$(wildcard static/images/$$*/*) | $(PANDOC_BIN)
	$(frontmatter) | $(PANDOC) $(BLOG_OPTS) -o $@

$(BUILD)/feed/%.html: content/blog/%.dj pandoc/feed.lua $(POST_FILTERS) | $(PANDOC_BIN)
	$(frontmatter) | $(PANDOC) $(FEED_OPTS) -M url=$(BLOG_URL)/$* -o $@

$(BUILD)/%.html: content/%.dj | $(PANDOC_BIN)
	$(frontmatter) | $(PANDOC) -o $@

$(BUILD)/cv.typ: content/cv.dj pandoc/cv.typ pandoc/cv.lua | $(PANDOC_BIN)
	$(frontmatter) | $(PANDOC_BIN) -f djot -t typst -s --template=pandoc/cv.typ \
	  --lua-filter=pandoc/cv.lua -V lastmod=$(CV_LASTMOD) -o $@

# Bundled fonts only, so the PDF looks the same wherever it is built
$(CV_PDF): $(BUILD)/cv.typ $(LITERATA) | $(TYPST_BIN)
	$(TYPST_BIN) compile --ignore-system-fonts --font-path $(FONTS) $< $@

# Typst reads the title and tags from the page's frontmatter itself, so they
# never pass through the shell
$(BUILD)/og/%.png: content/%.dj templates/og.typ $(FONTS)/Inter-Regular.ttf | $(TYPST_BIN)
	@mkdir -p $(dir $@)
	$(TYPST_BIN) compile --root . --ignore-system-fonts --font-path $(FONTS) \
	  --format png --ppi 72 --input src=/$< templates/og.typ $@

build: $(VENV_STAMP) $(ALL_HTML) $(CV_PDF) $(CARDS)
	$(PYTHON) build.py

serve: build
	$(PYTHON) serve.py $(PORT)

clean:
	rm -rf dist dist.zip $(BUILD) __pycache__
