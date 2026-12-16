# frozen_string_literal: true

# yard-gfm's additions to YARD's default layout. Every method defers to
# YARD::GFM, the gem's facade, so the logic lives in lib/ and is tested there.

# @return [Array<String>] YARD's stylesheets, then the alert stylesheet
def stylesheets
  super + YARD::GFM.stylesheets
end

# Renders an extra file (the README included) as YARD does, then copies the
# images it shows into the output directory. index.html is the README
# rendered a second time, so it rewrites without copying or warning again.
#
# @return [String] the file's HTML
def diskfile
  YARD::GFM.publish_images(super, document: @file.filename, serializer: options.serializer, copy: !options.index)
end
