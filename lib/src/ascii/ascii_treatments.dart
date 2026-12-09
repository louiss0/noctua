/// Visual component surfaces that a selective ASCII component treatment can
/// own.
///
/// These values intentionally name surfaces rather than component classes.
/// Surface-granular ownership lets independent treatments compose when they
/// affect different anatomy (for example segmented values plus a surrounding
/// calendar strip) and lets [AsciiThemeProfile] reject combinations that would
/// compete for the same visual surface.
enum AsciiComponentAnatomy {
  /// Stepper buttons, gauge readout, and value presentation for numeric
  /// stepper controls.
  numericStepperControl,

  /// Track, knob, scale, and readout presentation for numeric range controls.
  numericRangeControl,

  /// Horizontal radio option arrangement and tuner-style selection chrome.
  horizontalRadioOptions,

  /// Restrained dial treatment for compact single-select controls.
  compactSingleSelectControl,

  /// Presentation of a yes/no control's answer state and selection chrome.
  yesNoControl,

  /// Arrangement of checkbox-group or compact multi-select options.
  multiSelectOptionArrangement,

  /// State readout for standalone checkbox and switch controls.
  standaloneBooleanState,

  /// Checklist-style state rows inside grouped boolean or multi-select input.
  ///
  /// This surface is deliberately separate from
  /// [multiSelectOptionArrangement]: Checkbox Matrix may own the arrangement
  /// while Cockpit Checklist owns the state-row treatment.
  groupedBooleanStateRows,

  /// Delimiters, separators, and active-segment treatment of segmented civil
  /// date/time values.
  segmentedCivilValue,

  /// Calendar context surrounding date-oriented input.
  calendarContextStrip,

  /// Hierarchical tree presentation in file-picker controls.
  filePickerHierarchy,

  /// Path and list affordances in typed file-path controls.
  typedPathAffordance,

  /// Framing and marking of color palette swatch cells.
  colorPaletteGrid,

  /// Swatch-preview treatment attached to color text input.
  colorTextSwatchPreview,

  /// Heavy frame treatment around password or credential input.
  passwordInputFrame,

  /// Attachment and framing of a suggestion list beneath a text editor.
  suggestionListAttachment,
}

/// Closed catalog of selective ASCII component treatments.
///
/// Ordinary numeric text input deliberately has no readout anatomy: typed
/// numeric text is exact user text inside the editor, so Gauge Cluster keeps
/// it neutral rather than pretending alignment or gauge chrome. Password
/// masking likewise has no treatment-owned anatomy: strict-ASCII masking is
/// skin-level chrome that applies whenever an ASCII scope is active, so there
/// is no Vault-Door-specific mask surface to own.
///
/// Component treatments are selective visual adaptations, not independent
/// layout systems and not behavioral controllers. They preserve answer types,
/// state ownership, focus order, key ownership, validation contracts, and
/// submission ordering.
///
/// [ownedAnatomies] is the overlap-validation contract used by
/// [AsciiThemeProfile]. It is immutable and exhaustive for the surfaces the
/// treatment is allowed to replace or augment.
enum AsciiComponentTreatment {
  /// Instrument-like treatment for numeric steppers, ranges, and readouts.
  gaugeCluster({
    AsciiComponentAnatomy.numericStepperControl,
    AsciiComponentAnatomy.numericRangeControl,
  }),

  /// Tuned-dial treatment for horizontal radio, compact single-select, and
  /// yes/no controls.
  radioDial({
    AsciiComponentAnatomy.horizontalRadioOptions,
    AsciiComponentAnatomy.compactSingleSelectControl,
    AsciiComponentAnatomy.yesNoControl,
  }),

  /// Matrix arrangement for suitable checkbox groups and multi-select input.
  checkboxMatrix({AsciiComponentAnatomy.multiSelectOptionArrangement}),

  /// Bracketed, fixed-width treatment for segmented civil date/time values.
  segmentLedger({AsciiComponentAnatomy.segmentedCivilValue}),

  /// Hierarchical tree treatment for file pickers and typed path affordances.
  pathExplorer({
    AsciiComponentAnatomy.filePickerHierarchy,
    AsciiComponentAnatomy.typedPathAffordance,
  }),

  /// Framed swatch-cell treatment for color palette and color text input.
  swatchboard({
    AsciiComponentAnatomy.colorPaletteGrid,
    AsciiComponentAnatomy.colorTextSwatchPreview,
  }),

  /// Heavy credential frame and ASCII mask treatment for password input.
  vaultDoor({AsciiComponentAnatomy.passwordInputFrame}),

  /// Attached drawer treatment for typeahead suggestions.
  suggestionDock({AsciiComponentAnatomy.suggestionListAttachment}),

  /// Checklist-style boolean state treatment for checkbox, switch, yes/no,
  /// and suitable grouped multi-select rows.
  cockpitChecklist({
    AsciiComponentAnatomy.standaloneBooleanState,
    AsciiComponentAnatomy.groupedBooleanStateRows,
    AsciiComponentAnatomy.yesNoControl,
  }),

  /// Calendar context treatment surrounding date-oriented input.
  calendarStrip({AsciiComponentAnatomy.calendarContextStrip});

  const AsciiComponentTreatment(this.ownedAnatomies);

  /// Immutable visual surfaces owned by this treatment.
  final Set<AsciiComponentAnatomy> ownedAnatomies;
}

/// Form-shell surfaces that a selective ASCII shell treatment can own.
///
/// Shell treatments target workflow, navigation, progress, review,
/// validation, submission, and branding chrome. They do not convert one form
/// container into another or change structural target semantics.
enum AsciiShellSurface {
  /// Paginated progress or step-position presentation.
  paginatedProgress,

  /// Paginated breadcrumb or back/next navigation readout.
  paginatedNavigation,

  /// Operational module heading or status header surface.
  shellHeader,

  /// Stage/card presentation for rotating or paginated workflow shells.
  workflowStageCards,

  /// General workflow progress or status framing.
  workflowStatus,

  /// Staged submission/progress presentation.
  submissionPipeline,

  /// Review rows, edit affordances, signature chrome, and final-submit
  /// document treatment.
  reviewDocument,

  /// Validation summary, issue markers, and focus-invalid-field chrome.
  validationSummary,

  /// Quiet title or header branding surface.
  shellTitleBranding,
}

/// Closed catalog of selective ASCII shell treatments.
///
/// A profile contains at most one shell treatment. Unsupported combinations
/// must fall back to ordinary shell chrome rather than altering form type,
/// state retention, focus order, submission behavior, or structural targets.
enum AsciiShellTreatment {
  /// Vertical progress rail for paginated-form steps.
  stepRail({AsciiShellSurface.paginatedProgress}),

  /// Breadcrumb progress/navigation readout for paginated forms.
  breadcrumbWizard({AsciiShellSurface.paginatedNavigation}),

  /// Compact milestone/stepper header for paginated forms.
  milestoneLine({AsciiShellSurface.paginatedProgress}),

  /// Operational module headings, counters, and completion/status chrome.
  missionControl({
    AsciiShellSurface.shellHeader,
    AsciiShellSurface.workflowStatus,
  }),

  /// Transfer/status framing for file-oriented or deployment-style workflows.
  packetTracker({AsciiShellSurface.workflowStatus}),

  /// Staged submission/progress treatment.
  pipelineRunner({
    AsciiShellSurface.submissionPipeline,
    AsciiShellSurface.workflowStatus,
  }),

  /// Stage/card presentation where rotating or paginated semantics support it
  /// honestly.
  kanbanConsole({AsciiShellSurface.workflowStageCards}),

  /// Review-first rows, edit affordances, signature chrome, and final-submit
  /// placement.
  reviewSpine({AsciiShellSurface.reviewDocument}),

  /// Validation-summary and focus-invalid-field treatment.
  triageConsole({AsciiShellSurface.validationSummary}),

  /// Restrained Noctua branding on an existing title/header surface.
  nightOwl({AsciiShellSurface.shellTitleBranding});

  const AsciiShellTreatment(this.ownedSurfaces);

  /// Immutable shell surfaces owned by this treatment.
  final Set<AsciiShellSurface> ownedSurfaces;
}
