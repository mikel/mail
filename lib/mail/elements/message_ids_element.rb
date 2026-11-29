# encoding: utf-8
# frozen_string_literal: true
require 'mail/parsers/message_ids_parser'
require 'mail/utilities'

module Mail
  class MessageIdsElement #:nodoc:
    def self.parse(string)
      new(string).tap(&:message_ids)
    end

    attr_reader :message_ids

    def initialize(string)
      @message_ids = parse(string)
    end

    def message_id
      message_ids.first
    end

    private
      # Folding whitespace around "@" and at the ends of a msg-id is not part of
      # the id (RFC 5322 3.6.4). A quoted local-part, or a space elsewhere in an
      # unquoted id, is left as it was parsed.
      def strip_folding_whitespace(message_id)
        return message_id if message_id.include?('"')

        message_id
          .gsub(/[ \t]*\r\n[ \t]*/, '')
          .gsub(/\A[ \t]+|[ \t]+\z/, '')
          .gsub(/[ \t]*@[ \t]*/, '@')
          .delete("\t")
      end

      def parse(string)
        if Utilities.blank? string
          []
        else
          Mail::Parsers::MessageIdsParser.parse(string).message_ids.map do |message_id|
            strip_folding_whitespace(message_id)
          end
        end
      end
  end
end
