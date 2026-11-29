# encoding: utf-8
# frozen_string_literal: true
require 'spec_helper'
require 'mail/multibyte/chars'

RSpec.describe Mail::Multibyte::Chars do
  it "should upcase" do
    chars = described_class.new('Laurent, où sont les tests ?')
    expect(chars.upcase).to eq("LAURENT, OÙ SONT LES TESTS ?")
  end

  it "should downcase" do
    chars = described_class.new('VĚDA A VÝZKUM')
    expect(chars.downcase).to eq("věda a výzkum")
  end

  if 'string'.respond_to?(:force_encoding)
    it "doesn't mutate input string encoding" do
      s = 'ascii'.dup.force_encoding(Encoding::US_ASCII)
      described_class.new(s)
      expect(s.encoding).to eq(Encoding::US_ASCII)
    end
  end
end

RSpec.describe Mail::Multibyte::Unicode do
  def tidy(bytes, force = false)
    described_class.tidy_bytes(bytes.pack("C*"), force)
  end

  it "keeps valid UTF-8, including 4-byte characters above U+3FFFF" do
    expect(tidy([0xC3, 0xA9]).unpack("U*")).to eq [0xE9]
    expect(tidy([0xE2, 0x82, 0xAC]).unpack("U*")).to eq [0x20AC]
    expect(tidy([0xF0, 0x9F, 0x98, 0x80]).unpack("U*")).to eq [0x1F600]
    expect(tidy([0xF1, 0x80, 0x80, 0x80]).unpack("U*")).to eq [0x40000]
    expect(tidy([0xF4, 0x8F, 0xBF, 0xBF]).unpack("U*")).to eq [0x10FFFF]
  end

  it "still maps a CP1252 byte that is not a UTF-8 sequence" do
    expect(tidy([0x93]).unpack("U*")).to eq [0x201C]
    expect(tidy([0x93], true).unpack("U*")).to eq [0x201C]
    expect(tidy([])).to eq ""
  end

  it "replaces overlong, surrogate, out-of-range, and truncated sequences" do
    [
      [0xC0, 0xAF],
      [0xE0, 0x81, 0x81],
      [0xED, 0xA0, 0x80],
      [0xF4, 0x90, 0x80, 0x80],
      [0xF0, 0x80, 0x80, 0x80],
      [0xE2, 0x82]
    ].each do |bytes|
      result = tidy(bytes)
      expect(result).to be_valid_encoding
      expect(result.unpack("U*")).not_to include(0xD800)
    end
  end

  it "does not swallow a character that follows a bad lead" do
    result = tidy([0xED, 0xA0, 0x80, 0xC3, 0xA9])
    expect(result).to be_valid_encoding
    codepoints = result.unpack("U*")
    expect(codepoints).to include(0xE9)
    expect(codepoints).not_to include(0xD800)

    followed_by_ascii = tidy([0xE2, 0x82, 0x41])
    expect(followed_by_ascii).to be_valid_encoding
    expect(followed_by_ascii.unpack("U*")).to include(0x41)
  end
end
