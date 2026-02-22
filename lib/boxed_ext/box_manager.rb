# frozen_string_literal: true

module BoxedExt
  class BoxManager
    def initialize
      @boxes = {}
    end

    def get_or_create(name, source: nil, file: nil)
      name = name.to_sym
      @boxes[name] ||= create_box(source, file)
    end

    def clear
      @boxes.clear
    end

    private

    def create_box(source, file)
      box = Ruby::Box.new
      if file
        box.require(file)
      elsif source
        box.eval(source)
      end
      box
    end
  end
end
