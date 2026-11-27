import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'ludo_game.dart';

const _colors = [Color(0xFFE65E68), Color(0xFF43AE78), Color(0xFFF1C64E), Color(0xFF5593DF)];
const _names = ['Red', 'Green', 'Yellow', 'Blue'];
const _modes = ['Player vs System', '2 Players', '3 Players', '4 Players'];
const _track = <Offset>[
  Offset(1,6),Offset(2,6),Offset(3,6),Offset(4,6),Offset(5,6),
  Offset(6,5),Offset(6,4),Offset(6,3),Offset(6,2),Offset(6,1),Offset(6,0),Offset(7,0),Offset(8,0),
  Offset(8,1),Offset(8,2),Offset(8,3),Offset(8,4),Offset(8,5),
  Offset(9,6),Offset(10,6),Offset(11,6),Offset(12,6),Offset(13,6),Offset(14,6),Offset(14,7),Offset(14,8),
  Offset(13,8),Offset(12,8),Offset(11,8),Offset(10,8),Offset(9,8),
  Offset(8,9),Offset(8,10),Offset(8,11),Offset(8,12),Offset(8,13),Offset(8,14),Offset(7,14),Offset(6,14),
  Offset(6,13),Offset(6,12),Offset(6,11),Offset(6,10),Offset(6,9),
  Offset(5,8),Offset(4,8),Offset(3,8),Offset(2,8),Offset(1,8),Offset(0,8),Offset(0,7),Offset(0,6),
];
Offset _yard(int p) => [Offset.zero, const Offset(9,0), const Offset(9,9), const Offset(0,9)][p];
Offset _lane(int p, int step) => [Offset(step.toDouble(),7), Offset(7,step.toDouble()), Offset(14-step.toDouble(),7), Offset(7,14-step.toDouble())][p];
Offset _tokenCell(LudoGame g,int p,int i,[int? progress]) {
  final step = progress ?? g.tokens[p][i];
  if (step < 0) return _yard(p) + Offset(1.5 + (i%2)*2, 1.5 + (i~/2)*2);
  if (step <= 50) return _track[g.track(p,step)];
  if (step < 56) return _lane(p,step-50);
  return [const Offset(6.3,7),const Offset(7,6.3),const Offset(7.7,7),const Offset(7,7.7)][p];
}
// Fan overlapping pieces out so every token remains individually tappable.
List<(int,int,Offset)> _tokenPositions(LudoGame g) {
  final groups = <Offset,List<(int,int)>>{};
  for (final p in g.players) {
    for (var i=0;i<4;i++) { (groups[_tokenCell(g,p,i)] ??= []).add((p,i)); }
  }
  return [for (final entry in groups.entries) for (var n=0;n<entry.value.length;n++)
    (entry.value[n].$1,entry.value[n].$2,entry.key + const Offset(.5,.5) +
      (entry.value.length==1 ? Offset.zero : Offset((n%4-((entry.value.length<4 ? entry.value.length : 4)-1)/2)*.22,(n~/4-( (entry.value.length-1)~/4)/2)*.22)))];
}

class LudoPage extends StatefulWidget {
  const LudoPage({super.key});
  @override
  State<LudoPage> createState()=>_LudoPageState();
}
class _LudoPageState extends State<LudoPage> with TickerProviderStateMixin, WidgetsBindingObserver {
  final game=LudoGame();
  int mode=0;
  Timer? timer;
  bool suspended=false;
  bool rolling=false;
  bool soundEnabled=true;
  final soundTimers=<Timer>[];
  int soundedStep=0;
  void stopSounds() {
    for(final timer in soundTimers) { timer.cancel(); }
    soundTimers.clear();
  }
  void sound(List<int> beats) {
    stopSounds();
    if(!soundEnabled || suspended) return;
    for(final delay in beats) {
      soundTimers.add(Timer(Duration(milliseconds:delay),() {
        if(mounted && soundEnabled && !suspended) {
          final desktop=defaultTargetPlatform==TargetPlatform.windows || defaultTargetPlatform==TargetPlatform.linux || defaultTargetPlatform==TargetPlatform.macOS;
          SystemSound.play(desktop ? SystemSoundType.alert : SystemSoundType.click).catchError((Object error) {});
        }
      }));
    }
  }
  int pendingRoll=0;
  late final AnimationController diceAnimation;
  late final AnimationController tokenAnimation;
  late final AnimationController captureAnimation;
  late final AnimationController finishAnimation;
  late final AnimationController winAnimation;
  (int,int)? finishedToken;
  bool get finishing=>finishedToken!=null;
  final returningTokens=<(int,int,Offset,Offset)>[];
  bool get returning=>returningTokens.isNotEmpty;
  int? movingToken;
  List<Offset> movePath=[];
  bool get moving=>movingToken!=null;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    winAnimation=AnimationController(vsync:this,duration:const Duration(seconds:3));
    finishAnimation=AnimationController(vsync:this,duration:const Duration(milliseconds:750))
      ..addListener(() { if(mounted && finishing) setState(() {}); })
      ..addStatusListener((status) {
        if(status!=AnimationStatus.completed || !mounted || !finishing) return;
        setState(()=>finishedToken=null);
        if(game.winner!=null) {
          sound([0,100,200,400,650,760,870]);
          winAnimation.forward(from:0);
        } else { schedule(); }
      });
    captureAnimation=AnimationController(vsync:this,duration:const Duration(milliseconds:650))
      ..addListener(() { if(mounted && returning) setState(() {}); })
      ..addStatusListener((status) {
        if(status!=AnimationStatus.completed || !mounted || !returning) return;
        setState(returningTokens.clear);
        schedule();
      });
    tokenAnimation=AnimationController(vsync:this)
      ..addListener(() {
        if(!mounted || !moving) return;
        final step=(tokenAnimation.value*(movePath.length-1)).floor();
        if(step>soundedStep) { soundedStep=step; sound([0]); }
        setState(() {});
      })
      ..addStatusListener((status) {
        if(status!=AnimationStatus.completed || !mounted || !moving) return;
        final before=_tokenPositions(game);
        final oldSteps=[for(final row in game.tokens) List<int>.of(row)];
        final mover=game.player, token=movingToken!;
        setState(() {
          game.move(movingToken!);
          if(game.tokens[mover][token]==56 && oldSteps[mover][token]!=56) finishedToken=(mover,token);
          movingToken=null;
          movePath=[];
          final after=_tokenPositions(game);
          for(final t in before) {
            if(oldSteps[t.$1][t.$2]>=0 && game.tokens[t.$1][t.$2]==-1) {
              final home=after.firstWhere((v)=>v.$1==t.$1 && v.$2==t.$2).$3;
              returningTokens.add((t.$1,t.$2,t.$3,home));
            }
          }
        });
        if(finishing) { finishAnimation.forward(from:0); }
        else if(returning) { sound([0,90,220]); captureAnimation.forward(from:0); } else { schedule(); }
      });
    diceAnimation=AnimationController(vsync:this,duration:const Duration(milliseconds:1100))
      ..addStatusListener((status) {
        if(status!=AnimationStatus.completed || !rolling || !mounted) return;
        setState(() { rolling=false; game.roll(result:pendingRoll); });
        schedule();
      });
  }
  @override
  void dispose() { stopSounds(); timer?.cancel(); finishAnimation.dispose(); winAnimation.dispose(); captureAnimation.dispose(); tokenAnimation.dispose(); diceAnimation.dispose(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    suspended=state!=AppLifecycleState.resumed;
    if(suspended) {
      stopSounds();
      timer?.cancel();
      if(rolling) diceAnimation.stop();
      if(moving) tokenAnimation.stop();
      if(returning) captureAnimation.stop();
      if(finishing) finishAnimation.stop();
      winAnimation.stop();
    } else if(rolling) {
      diceAnimation.forward();
    } else if(moving) {
      tokenAnimation.forward();
    } else if(returning) {
      captureAnimation.forward();
    } else if(finishing) {
      finishAnimation.forward();
    } else {
      if(game.winner!=null && winAnimation.value<1) winAnimation.forward();
      schedule();
    }
  }
  void moveToken(int token) {
    if(finishing || returning || moving || rolling || suspended || !game.legal.contains(token)) return;
    timer?.cancel();
    final p=game.player;
    final from=game.tokens[p][token], to=game.destination(token);
    final origin=_tokenPositions(game).firstWhere((t)=>t.$1==p && t.$2==token).$3;
    setState(() {
      movingToken=token;
      movePath=[origin,for(var step=from<0 ? 0 : from+1;step<=to;step++)
        _tokenCell(game,p,token,step)+const Offset(.5,.5)];
    });
    tokenAnimation.duration=Duration(milliseconds:190*(movePath.length-1));
    soundedStep=0;
    tokenAnimation.forward(from:0);
  }
  void rollDice() {
    if(finishing || returning || moving || rolling || suspended || game.waiting || game.winner!=null) return;
    timer?.cancel();
    setState(() { pendingRoll=game.random.nextInt(6)+1; rolling=true; });
    sound([0,55,115,180,255,345,455,590,750]);
    diceAnimation.forward(from:0);
  }
  void schedule() {
    timer?.cancel();
    if(suspended || finishing || returning || moving || rolling || !game.ai || game.winner!=null) return;
    timer=Timer(const Duration(milliseconds:650),() {
      if(!mounted) return;
      if(game.waiting) {
        moveToken(game.chooseMove());
      } else { rollDice(); }
    });
  }
  void reset(int value) {
    stopSounds();
    timer?.cancel();
    diceAnimation.stop();
    tokenAnimation.stop();
    captureAnimation.stop();
    finishAnimation.reset();
    winAnimation.reset();
    finishedToken=null;
    setState(() { returningTokens.clear(); movingToken=null; movePath=[]; rolling=false; pendingRoll=0; mode=value; game.reset(mode); });
    schedule();
  }
  @override
  Widget build(BuildContext context) {
    final movable=game.legal;
    final board=Center(child:AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(context,box) {
      final cell=box.maxWidth/15;
      final positions=_tokenPositions(game);
      if(moving) {
        final progress=tokenAnimation.value*(movePath.length-1);
        final segment=progress.floor().clamp(0,movePath.length-2).toInt();
        final fraction=(progress-segment).clamp(0.0,1.0).toDouble();
        final at=Offset.lerp(movePath[segment],movePath[segment+1],Curves.easeInOut.transform(fraction))!
          +Offset(0,-math.sin(fraction*math.pi)*.18);
        positions.removeWhere((t)=>t.$1==game.player && t.$2==movingToken);
        positions.add((game.player,movingToken!,at));
      }
      if(returning) {
        final t=captureAnimation.value;
        for(final token in returningTokens) {
          final at=Offset.lerp(token.$3,token.$4,Curves.easeInOutCubic.transform(t))!
            +Offset(0,-math.sin(t*math.pi)*.8);
          positions.removeWhere((v)=>v.$1==token.$1 && v.$2==token.$2);
          positions.add((token.$1,token.$2,at));
        }
      }
      return GestureDetector(behavior:HitTestBehavior.opaque,onTapUp:(event) {
        if(finishing || returning || moving || rolling || game.ai || game.winner!=null) return;
        int? selected;
        var nearest=cell*.5;
        for(final t in positions) {
          if(t.$1!=game.player || !movable.contains(t.$2)) continue;
          final distance=(event.localPosition-t.$3*cell).distance;
          if(distance<nearest) { nearest=distance; selected=t.$2; }
        }
        if(selected!=null) moveToken(selected!);
      },child:CustomPaint(painter:_LudoPainter(game,positions),foregroundPainter:finishing ? _FinishPainter(
        positions.firstWhere((t)=>t.$1==finishedToken!.$1 && t.$2==finishedToken!.$2).$3,
        _colors[finishedToken!.$1],finishAnimation.value) : null));
    })));
    final controls=Column(mainAxisSize:MainAxisSize.min,children:[
      Text(game.winner!=null ? '${_names[game.winner!]} wins!' : '${_names[game.player]}${game.ai ? ' (System)' : ''}’s turn',
        textAlign:TextAlign.center,style:TextStyle(color:_colors[game.winner ?? game.player],fontSize:21,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        Semantics(liveRegion:true,label:rolling ? 'Dice rolling' : 'Dice: ${game.dice}',
          child:AnimatedBuilder(animation:diceAnimation,builder:(context,child) {
            // Finish the tumble early and hold the result before enabling moves.
            final t=(diceAnimation.value/.78).clamp(0.0,1.0).toDouble();
            final tumbling=rolling && t<1;
            final remaining=tumbling ? math.pow(1-t,3).toDouble() : 0.0;
            final bounce=tumbling ? math.sin(t*math.pi*3).abs()*(1-t)*14 : 0.0;
            return SizedBox(width:64,height:64,child:CustomPaint(painter:_DicePainter(
              pendingRoll,
              x:remaining*math.pi*4, y:remaining*math.pi*2,
              z:tumbling ? math.sin(t*math.pi*5)*(1-t)*.35 : 0,
              lift:bounce,
            )));
          })),
        const SizedBox(width:12),
        FilledButton(onPressed:finishing || returning || moving || rolling || game.ai || game.waiting || game.winner!=null ? null : rollDice,
          child:Text(rolling ? 'Rolling…' : 'Roll dice')),
      ]),
      const SizedBox(height:8),
      Text(game.message,textAlign:TextAlign.center,style:const TextStyle(fontSize:12)),
      const SizedBox(height:8),
      Wrap(alignment:WrapAlignment.center,spacing:12,children:[for(final p in game.players)
        Text('${_names[p]}: ${game.tokens[p].where((v)=>v==56).length}/4 home',style:TextStyle(color:_colors[p],fontSize:12))]),
      TextButton(onPressed:()=>reset(mode),child:const Text('Restart')),
    ]);
    return Scaffold(appBar:AppBar(title:const Text('Ludo'),actions:[
      IconButton(tooltip:soundEnabled ? 'Mute sounds' : 'Enable sounds',
        icon:Icon(soundEnabled ? Icons.volume_up : Icons.volume_off),
        onPressed:() { stopSounds(); setState(()=>soundEnabled=!soundEnabled); }),
      PopupMenuButton<int>(tooltip:'Game mode',initialValue:mode,onSelected:reset,
        itemBuilder:(context)=>[for(var i=0;i<_modes.length;i++) CheckedPopupMenuItem(value:i,checked:mode==i,child:Text(_modes[i]))]),
    ]),body:Stack(children:[SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:LayoutBuilder(builder:(context,box)=>
      box.maxWidth>box.maxHeight ? Row(children:[Expanded(child:board),const SizedBox(width:12),Expanded(child:FittedBox(fit:BoxFit.scaleDown,child:SizedBox(width:(box.maxWidth-12)/2,child:controls)))])
      : Column(children:[Text(_modes[mode],style:const TextStyle(color:Colors.white60)),Expanded(child:board),controls]),
    ))),
      if(game.winner!=null) Positioned.fill(child:IgnorePointer(child:AnimatedBuilder(
        animation:winAnimation,builder:(context,child)=>CustomPaint(painter:_WinPainter(winAnimation.value,_colors[game.winner!]))))),
    ]));
  }
}

class _LudoPainter extends CustomPainter {
  _LudoPainter(this.game,this.positions);
  final LudoGame game;
  final List<(int,int,Offset)> positions;
  @override
  void paint(Canvas canvas,Size size) {
    final c=size.width/15;
    final paint=Paint();
    void square(Offset at,Color color) {
      final rect=Rect.fromLTWH(at.dx*c,at.dy*c,c,c);
      canvas.drawRect(rect,paint..style=PaintingStyle.fill..color=color);
      canvas.drawRect(rect,paint..style=PaintingStyle.stroke..strokeWidth=.6..color=const Color(0xFF455064));
    }
    canvas.drawRect(Offset.zero & size,paint..style=PaintingStyle.fill..color=const Color(0xFFF1F0E8));
    for(var p=0;p<4;p++) {
      final yard=_yard(p)*c;
      canvas.drawRect(Rect.fromLTWH(yard.dx,yard.dy,6*c,6*c),paint..color=_colors[p]);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(yard.dx+c,yard.dy+c,4*c,4*c),Radius.circular(c*.4)),paint..color=Colors.white);
      for(var i=0;i<4;i++) { canvas.drawCircle(yard+Offset(2.0+(i%2)*2,2.0+(i~/2)*2)*c,c*.38,paint..color=_colors[p].withValues(alpha:.25)); }
      final playerIndex=game.players.indexOf(p);
      final label=playerIndex<0 ? '${_names[p]} · inactive'
        : '${game.computers.contains(p) ? 'System' : 'Player ${playerIndex+1}'} · ${_names[p]}';
      final text=TextPainter(text:TextSpan(text:label,style:TextStyle(
        color:p==2 ? const Color(0xFF293141) : Colors.white,
        fontSize:c*.48,fontWeight:FontWeight.bold)),textDirection:TextDirection.ltr,maxLines:1)
        ..layout(maxWidth:5.6*c);
      text.paint(canvas,yard+Offset((6*c-text.width)/2,(c-text.height)/2));
      text.dispose();
      for(var step=1;step<=5;step++) { square(_lane(p,step),_colors[p].withValues(alpha:.65)); }
      final center=Offset(7.5,7.5)*c;
      final corners=[const Offset(6,6),const Offset(9,6),const Offset(9,9),const Offset(6,9)];
      final path=Path()..moveTo(center.dx,center.dy)..lineTo(corners[p].dx*c,corners[p].dy*c)
        ..lineTo(corners[(p+3)%4].dx*c,corners[(p+3)%4].dy*c)..close();
      canvas.drawPath(path,paint..style=PaintingStyle.fill..color=_colors[p]);
    }
    for(var i=0;i<52;i++) {
      square(_track[i],i%13==0 ? _colors[i~/13] : const Color(0xFFF5F3EA));
      if(LudoGame.safe.contains(i)) {
        final center=(_track[i]+const Offset(.5,.5))*c;
        canvas.drawCircle(center,c*.22,paint..style=PaintingStyle.stroke..strokeWidth=1.5..color=const Color(0xFF647064));
      }
    }
    final legal=game.legal;
    for(final t in positions) {
      final center=t.$3*c;
      final count=positions.where((other)=>(other.$3-t.$3).distance<.85).length;
      final radius=c*(count>1 ? .19 : .34);
      if(t.$1==game.player && legal.contains(t.$2)) {
        canvas.drawCircle(center,radius+c*.08,paint..style=PaintingStyle.fill..color=const Color(0xFFFFEC87));
      }
      canvas.drawCircle(center,radius,paint..style=PaintingStyle.fill..color=_colors[t.$1]);
      canvas.drawCircle(center,radius,paint..style=PaintingStyle.stroke..strokeWidth=1.4..color=const Color(0xFF172231));
      canvas.drawCircle(center-Offset(radius*.25,radius*.25),radius*.25,paint..style=PaintingStyle.fill..color=Colors.white70);
    }
  }
  @override
  bool shouldRepaint(covariant _LudoPainter oldDelegate)=>true;
}
class _DicePainter extends CustomPainter {
  _DicePainter(this.value,{this.x=0,this.y=0,this.z=0,this.lift=0});
  final int value;
  final double x,y,z,lift;
  @override
  void paint(Canvas canvas,Size size) {
    final unit=size.width*.29;
    final center=Offset(size.width/2,size.height/2-lift);
    final paint=Paint();
    canvas.drawOval(Rect.fromCenter(center:Offset(size.width/2,size.height*.84),
      width:unit*1.8+lift*.4,height:unit*.35),
      paint..color=Colors.black.withValues(alpha:.22-lift*.008)..maskFilter=const MaskFilter.blur(BlurStyle.normal,3));
    paint.maskFilter=null;
    (double,double,double) rotate((double,double,double) v) {
      final a=v.$1, b=v.$2*math.cos(x)-v.$3*math.sin(x), c=v.$2*math.sin(x)+v.$3*math.cos(x);
      final d=a*math.cos(y)+c*math.sin(y), e=-a*math.sin(y)+c*math.cos(y);
      return (d*math.cos(z)-b*math.sin(z),d*math.sin(z)+b*math.cos(z),e);
    }
    Offset project((double,double,double) p) {
      final perspective=5/(5-p.$3);
      return center+Offset(p.$1,p.$2)*unit*perspective;
    }
    const vertices=< (double,double,double) >[
      (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1),
      (-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
    ];
    const faces=[[0,1,2,3],[5,4,7,6],[1,5,6,2],[4,0,3,7],[4,5,1,0],[3,2,6,7]];
    const normals=< (double,double,double) >[(0,0,1),(0,0,-1),(1,0,0),(-1,0,0),(0,-1,0),(0,1,0)];
    final front=value==0 ? 1 : value;
    final others=[1,2,3,4,5,6]..removeWhere((n)=>n==front || n==7-front);
    final side=others.first;
    final top=others.firstWhere((n)=>n!=side && n!=7-side);
    final numbers=[front,7-front,side,7-side,top,7-top];
    final rotated=vertices.map(rotate).toList();
    // Clip the projected cube to a rounded silhouette, retaining joined faces.
    final projected=rotated.map(project).toList()
      ..sort((a,b)=>a.dx==b.dx ? a.dy.compareTo(b.dy) : a.dx.compareTo(b.dx));
    double cross(Offset a,Offset b,Offset c)=>(b.dx-a.dx)*(c.dy-a.dy)-(b.dy-a.dy)*(c.dx-a.dx);
    List<Offset> half(Iterable<Offset> points) {
      final hull=<Offset>[];
      for(final p in points) {
        while(hull.length>=2 && cross(hull[hull.length-2],hull.last,p)<=0) { hull.removeLast(); }
        hull.add(p);
      }
      return hull..removeLast();
    }
    final hull=[...half(projected),...half(projected.reversed)];
    final silhouette=Path();
    for(var i=0;i<hull.length;i++) {
      final corner=hull[i], previous=hull[(i+hull.length-1)%hull.length], next=hull[(i+1)%hull.length];
      final radius=math.min(unit*.22,math.min((previous-corner).distance,(next-corner).distance)*.3);
      final entry=corner+(previous-corner)/(previous-corner).distance*radius;
      final exit=corner+(next-corner)/(next-corner).distance*radius;
      if(i==0) { silhouette.moveTo(entry.dx,entry.dy); } else { silhouette.lineTo(entry.dx,entry.dy); }
      silhouette.quadraticBezierTo(corner.dx,corner.dy,exit.dx,exit.dy);
    }
    silhouette.close();
    canvas.save();
    canvas.clipPath(silhouette,doAntiAlias:true);
    final visible=[for(var f=0;f<6;f++) if(rotate(normals[f]).$3>.02) f];
    visible.sort((a,b)=>rotate(normals[a]).$3.compareTo(rotate(normals[b]).$3));
    for(final f in visible) {
      final corners=faces[f].map((i)=>project(rotated[i])).toList();
      final path=Path()..addPolygon(corners,true);
      final light=rotate(normals[f]);
      final shade=(205+40*light.$3-12*light.$2).round().clamp(180,255).toInt();
      canvas.drawPath(path,paint..style=PaintingStyle.fill..color=Color.fromARGB(255,shade,shade,shade));
      canvas.drawPath(path,paint..style=PaintingStyle.stroke..strokeWidth=1..strokeJoin=StrokeJoin.round..color=const Color(0xFFBBC2CC));
      final number=value==0 ? 0 : numbers[f];
      final dots=<Offset>[
        if(number.isOdd) const Offset(.5,.5),
        if(number>=2) ...[const Offset(.25,.25),const Offset(.75,.75)],
        if(number>=4) ...[const Offset(.75,.25),const Offset(.25,.75)],
        if(number==6) ...[const Offset(.25,.5),const Offset(.75,.5)],
      ];
      Offset onFace(double u,double v) {
        final ids=faces[f];
        final a=rotated[ids[0]], b=rotated[ids[1]], c=rotated[ids[2]], d=rotated[ids[3]];
        double blend(double a,double b,double c,double d)=>a*(1-u)*(1-v)+b*u*(1-v)+c*u*v+d*(1-u)*v;
        return project((blend(a.$1,b.$1,c.$1,d.$1),blend(a.$2,b.$2,c.$2,d.$2),blend(a.$3,b.$3,c.$3,d.$3)));
      }
      for(final dot in dots) {
        final pip=Path();
        for(var k=0;k<20;k++) {
          final angle=k*math.pi/10;
          final p=onFace(dot.dx+math.cos(angle)*.075,dot.dy+math.sin(angle)*.075);
          if(k==0) { pip.moveTo(p.dx,p.dy); } else { pip.lineTo(p.dx,p.dy); }
        }
        pip.close();
        canvas.drawPath(pip,paint..style=PaintingStyle.fill..color=const Color(0xFF253044));
      }
    }
    canvas.restore();
    canvas.drawPath(silhouette,Paint()..style=PaintingStyle.stroke..strokeWidth=.8..color=const Color(0xFFBBC2CC));
  }
  @override
  bool shouldRepaint(covariant _DicePainter oldDelegate)=>value!=oldDelegate.value || x!=oldDelegate.x || y!=oldDelegate.y || z!=oldDelegate.z || lift!=oldDelegate.lift;
}

class _FinishPainter extends CustomPainter {
  _FinishPainter(this.point,this.color,this.t);
  final Offset point;
  final Color color;
  final double t;
  @override
  void paint(Canvas canvas,Size size) {
    final cell=size.width/15, center=point*(size.width/15);
    final fade=math.sin(t*math.pi).clamp(0.0,1.0).toDouble();
    final paint=Paint()..color=color.withValues(alpha:fade)..style=PaintingStyle.stroke..strokeWidth=2;
    canvas.drawCircle(center,cell*(.5+t*1.6),paint);
    canvas.drawCircle(center,cell*(.4+math.sin(t*math.pi)*.35),Paint()..color=Colors.white.withValues(alpha:fade*.75));
    for(var i=0;i<10;i++) {
      final angle=i*math.pi/5;
      final direction=Offset(math.cos(angle),math.sin(angle));
      canvas.drawLine(center+direction*cell*(.7+t),center+direction*cell*(1+t*1.7),paint..strokeCap=StrokeCap.round);
    }
  }
  @override
  bool shouldRepaint(covariant _FinishPainter old)=>old.t!=t || old.point!=point || old.color!=color;
}
class _WinPainter extends CustomPainter {
  _WinPainter(this.t,this.winnerColor);
  final double t;
  final Color winnerColor;
  @override
  void paint(Canvas canvas,Size size) {
    if(t<=0 || t>=1) return;
    final random=math.Random(42);
    final fade=((1-t)*4).clamp(0.0,1.0).toDouble();
    final colors=[..._colors,Colors.white,winnerColor];
    for(var i=0;i<100;i++) {
      final start=random.nextDouble()*size.width;
      final drift=(random.nextDouble()-.5)*size.width*.5;
      final delay=random.nextDouble()*.3;
      final progress=((t-delay)/(1-delay)).clamp(0.0,1.0).toDouble();
      if(progress==0) continue;
      final x=start+drift*progress;
      final y=-25+progress*progress*(size.height+70);
      final width=4+random.nextDouble()*5;
      canvas.save();
      canvas.translate(x,y);
      canvas.rotate(progress*(8+random.nextDouble()*12));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset.zero,width:width,height:width*.55),const Radius.circular(1)),
        Paint()..color=colors[i%colors.length].withValues(alpha:fade));
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(covariant _WinPainter old)=>old.t!=t || old.winnerColor!=winnerColor;
}
