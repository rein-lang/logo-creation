"""Read HTML from stdin and print "<kind><TAB><full address>" for each link of
an icon or an apple-touch-icon. The address is `-` when the link has none.
Usage: icon-links.py <page url>
"""

import sys
from html.parser import HTMLParser
from urllib.parse import urljoin

KINDS = ("icon", "apple-touch-icon")


class Icons(HTMLParser):
    def __init__(self):
        super().__init__()
        self.base = ""
        self.links = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        href = (attrs.get("href") or "").strip()
        if tag == "base":
            self.base = self.base or href
        if tag == "link":
            words = (attrs.get("rel") or "").lower().split()
            self.links += [(kind, href) for kind in KINDS if kind in words]


icons = Icons()
icons.feed(sys.stdin.buffer.read().decode("utf-8", "replace"))
base = urljoin(sys.argv[1], icons.base)
for kind, href in icons.links:
    print(kind, urljoin(base, href) if href else "-", sep="\t")
