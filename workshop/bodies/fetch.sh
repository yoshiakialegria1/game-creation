#!/bin/bash
# The free human bodies, hair and clothes (MakeHuman, CC0) that the people are made from.
# Only needed to change a person: the finished people are inside the games already.
set -e
cd "$(dirname "$0")"
mkdir -p downloads
pack=a8ee33f96791ed15534246ac88cc8b20f9da8f6a
base=a8bc2d54ff0ac92e78ff71431b1023eda42bf482
if [ ! -d downloads/HumanGenWeb/data ]; then
	mkdir -p downloads/HumanGenWeb
	curl -fsSL https://codeload.github.com/NastyFFM/HumanGenWeb/tar.gz/$pack | tar -xz -C downloads/HumanGenWeb --strip-components=1 HumanGenWeb-$pack/data
fi
curl -fsSL -o downloads/base.obj https://raw.githubusercontent.com/makehumancommunity/makehuman/$base/makehuman/data/3dobjs/base.obj
echo "5690bbb7e53f4762e329043e1462cb6b57ccd41a  downloads/base.obj" | sha1sum -c --quiet -
echo "bodies ready"
