// Sandevistan Protocol - the button on the game's perk screen that opens the tree (2026-12-09).
// Same way Custom Perk Framework adds its "Additional Perk Trees" button (a wrap of the attribute screen's
// OnInitialize - no replace); ours sits one row above it so both fit.
module SandevistanProtocol

import Codeware.UI.*

@addField(NewPerksCategoriesGameController)
private let m_spButton: ref<inkCanvas>;

@addField(NewPerksCategoriesGameController)
private let m_spPopup: ref<SPTreePopup>;

@wrapMethod(NewPerksCategoriesGameController)
protected cb func OnInitialize() -> Bool {
    let r = wrappedMethod();
    this.SPCreateButton();
    return r;
}

@addMethod(NewPerksCategoriesGameController)
private func SPCreateButton() -> Void {
    let skills = inkWidgetRef.Get(this.m_skillsScreenButton);
    if !IsDefined(skills) {
        return;
    }
    let parent = skills.GetParentWidget() as inkCompoundWidget;
    if !IsDefined(parent) {
        return;
    }
    let size = skills.GetSize();
    let b = new inkCanvas();
    b.SetName(n"SandevistanProtocolButton");
    b.SetAnchor(inkEAnchor.BottomRight);
    b.SetAnchorPoint(new Vector2(1.0, 1.0));
    b.SetMargin(new inkMargin(0.0, 0.0, 130.0, 380.0 + size.Y + 24.0));
    b.SetSize(size);
    b.SetInteractive(true);
    b.Reparent(parent);

    let bg = new inkImage();
    bg.SetAtlasResource(r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas");
    bg.SetTexturePart(n"cell_bg");
    bg.SetNineSliceScale(true);
    bg.SetAnchor(inkEAnchor.Fill);
    bg.SetTintColor(SPInk.Night());
    bg.SetOpacity(0.9);
    bg.Reparent(b);

    let frame = new inkImage();
    frame.SetName(n"frame");
    frame.SetAtlasResource(r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas");
    frame.SetTexturePart(n"cell_fg");
    frame.SetNineSliceScale(true);
    frame.SetAnchor(inkEAnchor.Fill);
    frame.SetTintColor(SPInk.Acc());
    frame.SetOpacity(0.6);
    frame.Reparent(b);

    let side = new inkImage();
    side.SetAtlasResource(r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas");
    side.SetTexturePart(n"item_side_fg");
    side.SetNineSliceScale(true);
    side.SetAnchor(inkEAnchor.CenterLeft);
    side.SetAnchorPoint(new Vector2(0.0, 0.5));
    side.SetMargin(new inkMargin(-2.0, 0.0, 0.0, 0.0));
    side.SetSize(new Vector2(6.0, size.Y));
    side.SetTintColor(SPInk.Rot());
    side.Reparent(b);

    let row = new inkHorizontalPanel();
    row.SetAnchor(inkEAnchor.Centered);
    row.SetAnchorPoint(new Vector2(0.5, 0.5));
    row.SetFitToContent(true);
    row.SetChildMargin(new inkMargin(8.0, 0.0, 8.0, 0.0));
    row.Reparent(b);

    let icon = new inkImage();
    icon.SetAtlasResource(SPInk.Icons());
    icon.SetTexturePart(n"Zero");
    icon.SetSize(new Vector2(64.0, 64.0));
    icon.SetTintColor(SPInk.Acc());
    icon.SetVAlign(inkEVerticalAlign.Center);
    icon.Reparent(row);

    let label = new inkText();
    label.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    label.SetFontStyle(n"Semi-Bold");
    label.SetFontSize(46);
    label.SetLetterCase(textLetterCase.UpperCase);
    label.SetText("Sandevistan");
    label.SetTintColor(SPInk.Lit());
    label.SetVAlign(inkEVerticalAlign.Center);
    label.Reparent(row);

    this.m_spButton = b;
    b.RegisterToCallback(n"OnRelease", this, n"OnSPButtonRelease");
    b.RegisterToCallback(n"OnHoverOver", this, n"OnSPButtonHoverOver");
    b.RegisterToCallback(n"OnHoverOut", this, n"OnSPButtonHoverOut");
}

@addMethod(NewPerksCategoriesGameController)
protected cb func OnSPButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
    if evt.IsAction(n"click") || evt.IsAction(n"tap") {
        this.PlaySound(n"Button", n"OnPress");
        this.m_spPopup = new SPTreePopup();
        this.m_spPopup.Open(this, this.m_player);
    }
    return false;
}

@addMethod(NewPerksCategoriesGameController)
protected cb func OnSPButtonHoverOver(evt: ref<inkPointerEvent>) -> Bool {
    let f = this.m_spButton.GetWidgetByPathName(n"frame");
    if IsDefined(f) {
        f.SetTintColor(SPInk.Lit());
        f.SetOpacity(1.0);
    }
    this.PlaySound(n"Button", n"OnHover");
    return false;
}

@addMethod(NewPerksCategoriesGameController)
protected cb func OnSPButtonHoverOut(evt: ref<inkPointerEvent>) -> Bool {
    let f = this.m_spButton.GetWidgetByPathName(n"frame");
    if IsDefined(f) {
        f.SetTintColor(SPInk.Acc());
        f.SetOpacity(0.6);
    }
    return false;
}

@wrapMethod(NewPerksCategoriesGameController)
protected cb func OnUninitialize() -> Bool {
    if IsDefined(this.m_spButton) {
        this.m_spButton.UnregisterFromCallback(n"OnRelease", this, n"OnSPButtonRelease");
        this.m_spButton.UnregisterFromCallback(n"OnHoverOver", this, n"OnSPButtonHoverOver");
        this.m_spButton.UnregisterFromCallback(n"OnHoverOut", this, n"OnSPButtonHoverOut");
    }
    return wrappedMethod();
}
