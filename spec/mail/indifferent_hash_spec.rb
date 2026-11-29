# encoding: utf-8
# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Mail::IndifferentHash do
  it "reverse_merge gives the receiver precedence and stays indifferent" do
    hash = Mail::IndifferentHash.new
    hash[:a] = "mine"
    hash[:b] = "mine"

    other = Mail::IndifferentHash.new(:b => "other", :c => "other")
    other.default = "fallback"

    merged = hash.reverse_merge(other)

    expect(merged).to be_a(Mail::IndifferentHash)
    expect(merged[:a]).to eq "mine"
    expect(merged["b"]).to eq "mine"
    expect(merged[:c]).to eq "other"
    expect(merged.default).to eq "fallback"
    expect(hash.keys).to eq ["a", "b"]

    subclass = Class.new(Mail::IndifferentHash)
    child = subclass.new(:a => "mine")
    expect(child.reverse_merge(:b => "other")).to be_a(subclass)
  end

  it "reverse_merge! replaces the receiver" do
    hash = Mail::IndifferentHash.new(:a => "mine")
    hash.reverse_merge!(:b => "other")

    expect(hash[:a]).to eq "mine"
    expect(hash["b"]).to eq "other"
  end

  it "symbolize_keys returns a plain hash without Active Support" do
    hash = Mail::IndifferentHash.new
    hash[:name] = "mail"
    hash[1] = "left alone"

    expect(hash.symbolize_keys).to eq({ name: "mail", 1 => "left alone" })
    expect(hash.symbolize_keys).to be_a(Hash)
    expect(hash.symbolize_keys).not_to be_a(Mail::IndifferentHash)
  end
end
