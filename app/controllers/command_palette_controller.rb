class CommandPaletteController < ApplicationController
  def current_ability
    @current_ability ||= CommandPaletteAbility.new(current_user)
  end

  # all published lectures
  def catalog
    authorize! :catalog, :command_palette
    render json: CommandPaletteCatalog.entries
  end

  # the user's own data
  def me
    authorize! :me, :command_palette
    render json: CommandPaletteUserData.new(current_user).as_json
  end

  # tags (and later more content) for the query typed into the palette
  def search
    authorize! :search, :command_palette
    render json: CommandPaletteSearch.new(current_user, params[:q]).as_json
  end
end
