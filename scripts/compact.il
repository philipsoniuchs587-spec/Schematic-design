;; Virtuoso IC6.1.8. Load only. Operate on unwired instances in a working copy.
;; Coordinates and clearances are in schematic user units. No global grid or PDK.
procedure(vcsPin(inst name)
  let((term box)
    term=dbFindTermByName(inst~>master name)
    unless(term && length(term~>pins)==1 && car(term~>pins)~>fig &&
           length(car(term~>pins)~>figs)<=1
      error("%s.%s needs a unique pin figure" inst~>name name))
    box=car(term~>pins)~>fig~>bBox
    dbTransformPoint(list((caar(box)+caadr(box))/2.0 (cadar(box)+cadadr(box))/2.0)
                     inst~>transform)
  )
)

;; A column is defined by one terminal, or the midpoint of an axial pair.
procedure(vcsAnchor(inst pins)
  let((a b)
    unless(member(length(pins) '(1 2)) error("Choose one or two anchor terminals"))
    a=vcsPin(inst car(pins))
    if(cdr(pins) then
      b=vcsPin(inst cadr(pins))
      list((car(a)+car(b))/2.0 (cadr(a)+cadr(b))/2.0)
    else a)
  )
)

procedure(vcsOnGrid(pt grid)
  unless(grid>0 error("Invalid snap pitch"))
  foreach(coord pt
    when(abs(coord - grid*round(coord/grid))>0.000001
      error("Point %L outside grid %g" pt grid)))
  pt
)

procedure(vcsPlace(inst pins target orient grid)
  let((a pos)
    inst~>orient=orient
    a=vcsAnchor(inst pins)
    pos=list(xCoord(inst~>xy)+xCoord(target)-xCoord(a)
             yCoord(inst~>xy)+yCoord(target)-yCoord(a))
    inst~>xy=vcsOnGrid(pos grid)
    foreach(term inst~>master~>terminals vcsOnGrid(vcsPin(inst term~>name) grid))
    a=vcsAnchor(inst pins)
    unless(abs(car(a)-car(target))<0.000001 && abs(cadr(a)-cadr(target))<0.000001
      error("%s cannot reach %L" inst~>name target))
    inst
  )
)

;; Minimum centre pitch from facing edges, including any extra text/track space
;; requested in gap. Pass the two anchors after orientation. 'y measures up.
procedure(vcsPitch(first a second b gap grid @optional (axis 'x))
  let((delta)
    unless(grid>0 && gap>=0 && member(axis '(x y)) error("Invalid pitch arguments"))
    delta=if(axis=='x then
      caadr(first~>bBox)-car(a) + car(b)-caar(second~>bBox)
    else
      cadadr(first~>bBox)-cadr(a) + cadr(b)-cadar(second~>bBox))
    grid*ceiling((delta+gap)/grid - 0.0000001)
  )
)

;; Centre an unwired pair. The common half-pitch is snapped up so neither
;; branch moves off grid. gap includes space needed by wires and display text.
procedure(vcsPair(left right pins center gap grid @optional (lo "R0") (ro "MY"))
  let((pitch half)
    vcsOnGrid(center grid)
    left~>orient=lo
    right~>orient=ro
    pitch=vcsPitch(left vcsAnchor(left pins) right vcsAnchor(right pins) gap grid)
    half=grid*ceiling(pitch/(2.0*grid) - 0.0000001)
    vcsPlace(left pins list(car(center)-half cadr(center)) lo grid)
    vcsPlace(right pins list(car(center)+half cadr(center)) ro grid)
    vcsMirror(left right car(center))
    half
  )
)

;; Verify the actual x-axis alignment of a mirrored left/right pair and all pins.
procedure(vcsMirror(left right axis)
  let((a b)
    foreach(term left~>master~>terminals
      a=vcsPin(left term~>name)
      b=vcsPin(right term~>name)
      unless(abs(car(a)+car(b)-2.0*axis)<0.000001 && abs(cadr(a)-cadr(b))<0.000001
        error("Asymmetric %s/%s.%s: %L vs %L" left~>name right~>name term~>name a b)))
    t
  )
)

;; Pairwise sweep of instance extents, including pins. CDF display can overflow
;; OA bBox, so also review the fully annotated export.
procedure(vcsSpace(cv gap)
  let((rest a b)
    unless(cv && gap>=0 error("Need a view and nonnegative spacing"))
    rest=cv~>instances
    while(rest
      a=car(rest)~>bBox
      foreach(other cdr(rest)
        b=other~>bBox
        unless(caadr(a)+gap<=caar(b) || caadr(b)+gap<=caar(a) ||
               cadadr(a)+gap<=cadar(b) || cadadr(b)+gap<=cadar(a)
          error("Check spacing: %s and %s" car(rest)~>name other~>name)))
      rest=cdr(rest))
    t
  )
)

;; One segment per call. An optional name must be attached to its own line.
procedure(vcsLine(cv a b grid @optional name at (just "lowerLeft") (height 0.0875))
  let((wire)
    vcsOnGrid(a grid)
    vcsOnGrid(b grid)
    when((car(a)==car(b) && cadr(a)==cadr(b)) || (car(a)!=car(b) && cadr(a)!=cadr(b))
      error("Need different, aligned endpoints: %L %L" a b))
    when(name
      unless(at && car(at)>=min(car(a) car(b)) && car(at)<=max(car(a) car(b)) &&
             cadr(at)>=min(cadr(a) cadr(b)) && cadr(at)<=max(cadr(a) cadr(b))
        error("%s: label must be on the segment" name)))
    wire=car(schCreateWire(cv "draw" "full" list(a b) 0.0 0.0 0.0))
    unless(wire error("Cannot draw %L to %L" a b))
    when(name
      unless(schCreateWireLabel(cv wire at name just "R0" "stick" height nil)
        error("Cannot label %s" name)))
    wire
  )
)

procedure(vcsSize(cv)
  let((box w h)
    box=cv~>bBox
    w=caadr(box)-caar(box)
    h=cadadr(box)-cadar(box)
    list(w h w*h)
  )
)
