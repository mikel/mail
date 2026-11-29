# encoding: utf-8
# frozen_string_literal: true
require 'mail/constants'
require 'mail/indifferent_hash'
require 'mail/encodings'

module Mail
  # ParameterHash is an intelligent Hash that allows you to add
  # parameter values including the MIME extension paramaters that
  # have the name*0="blah", name*1="bleh" keys, and will just return
  # a single key called name="blahbleh" and do any required un-encoding
  # to make that happen
  #
  # Parameters are defined in RFC2045. Split keys are in RFC2231.
  class ParameterHash < IndifferentHash #:nodoc:
    def [](key_name)
      key_pattern = Regexp.escape(key_name.to_s)
      pairs = []
      exact = nil

      each do |k,v|
        if k =~ /^#{key_pattern}(\*|$)/i
          if $1 == Constants::ASTERISK
            pairs << [k, v]
          else
            exact = k
          end
        end
      end

      if pairs.empty? # Just dealing with a single value pair
        super(exact || key_name)
      else # Dealing with a multiple value pair or a single encoded value pair
        assemble_continuations(key_name, pairs)
      end
    end

    def encoded
      map.sort_by { |a| a.first.to_s }.map! do |key_name, value|
        unless value.ascii_only?
          value = Mail::Encodings.param_encode(value)
          key_name = "#{key_name}*"
        end
        %Q{#{key_name}=#{Utilities.quote_token(value)}}
      end.join(";\r\n\s")
    end

    def decoded
      map.sort_by { |a| a.first.to_s }.map! do |key_name, value|
        %Q{#{key_name}=#{Utilities.quote_token(value)}}
      end.join("; ")
    end

    private

    # RFC 2231 marks encoding on each segment. Only an encoded segment is
    # percent-decoded, and the charset prefix belongs to the first encoded
    # segment. Joining first and then decoding turns a literal percent
    # sequence in an unencoded segment into a character (mail#1685).
    def assemble_continuations(key_name, pairs)
      encoding = nil
      saw_encoded = false
      pieces = pairs.map { |key, value| continuation_piece(key_name, key, value) }
      pieces.sort_by!(&:first)
      text = pieces.map do |_, encoded, value|
        if encoded
          unless saw_encoded
            if (match = value.match(/\A([\w\-]+)?'(\w\w)?'(.*)/))
              encoding = match[1]
              value = match[3]
            end
            saw_encoded = true
          end
          Utilities.uri_parser.unescape(value)
        else
          value
        end
      end.join
      Mail::Encodings.param_decode(text, encoding, unescape: false)
    end

    def continuation_piece(base, key, value)
      suffix = key.to_s[base.to_s.length..-1].to_s
      if suffix =~ /\A\*(\d+)?(\*)?\z/i
        index = $1 ? $1.to_i : 0
        encoded = !$2.nil? || $1.nil?
      else
        index = 0
        encoded = key.to_s.end_with?("*")
      end
      [index, encoded, value]
    end
  end
end
