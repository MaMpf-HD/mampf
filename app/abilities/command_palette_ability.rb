class CommandPaletteAbility
  include CanCan::Ability

  def initialize(_user)
    can [:catalog, :me, :search], :command_palette
  end
end
