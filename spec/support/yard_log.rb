# frozen_string_literal: true

# Captures what YARD logs during an example. Examples tagged
# `:fixture_project` get `capturing_log`.
module YardLog
  # Sends YARD's log to a buffer at warning level, and restores both after.
  # `yard -q` sets the level for the whole process, so without the reset one
  # quiet run would silence the warnings every later example asserts on.
  #
  # @yield the work to log
  # @return [String] everything logged
  def capturing_log
    logger = YARD::Logger.instance
    original_io = logger.io
    original_level = logger.level
    logger.io = StringIO.new
    logger.level = YARD::Logger::WARN
    yield
    logger.io.string
  ensure
    logger.io = original_io
    logger.level = original_level
  end
end

RSpec.configure do |config|
  config.include YardLog, :fixture_project
end
