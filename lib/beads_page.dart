import 'package:flutter/material.dart';

const _points = [
  Offset(0,0),Offset(1,0),Offset(2,0),Offset(3,0),Offset(4,0),
  Offset(0,1),Offset(1,1),Offset(2,1),Offset(3,1),Offset(4,1),
  Offset(0,2),Offset(1,2),Offset(2,2),Offset(3,2),Offset(4,2),
  Offset(0,3),Offset(1,3),Offset(2,3),Offset(3,3),Offset(4,3),
  Offset(0,4),Offset(1,4),Offset(2,4),Offset(3,4),Offset(4,4),
];
// Consecutive points are connected: rows, columns, X, then diamond.
const _lines = [
  [0,1,2,3,4],[5,6,7,8,9],[10,11,12,13,14],[15,16,17,18,19],[20,21,22,23,24],
  [0,5,10,15,20],[1,6,11,16,21],[2,7,12,17,22],[3,8,13,18,23],[4,9,14,19,24],
  [0,6,12,18,24],[4,8,12,16,20],
  [2,8,14],[14,18,22],[22,16,10],[10,6,2],
];
final _edges = [for (final line in _lines) for (var i=1;i<line.length;i++) (line[i-1],line[i])];
bool _connected(int a,int b) => _edges.any((e) => e == (a,b) || e == (b,a));

class _BeadsGame {
  List<int> beads = [];
  int turn = 1;
  int? selected, forced, winner;
  _BeadsGame() { reset(); }
  void reset() {
    beads = List.generate(25,(i) => i<12 ? -1 : i==12 ? 0 : 1);
    turn=1;
    selected=forced=winner=null;
  }
  Map<int,int?> moves(int from) {
    final result=<int,int?>{};
    for (var over=0;over<25;over++) {
      if (!_connected(from,over)) continue;
      if (beads[over]==0) {
        result[over]=null;
      } else if (beads[over]==-beads[from]) {
        final to=_points.indexOf(_points[over]*2-_points[from]);
        if (to>=0 && _connected(over,to) && beads[to]==0) result[to]=over;
      }
    }
    return result;
  }
  Map<int,Map<int,int?>> get legal {
    final all=<int,Map<int,int?>>{};
    for(var i=0;i<25;i++) {
      if(beads[i]==turn && (forced==null || forced==i)) all[i]=moves(i);
    }
    if(forced!=null) {
      for(final m in all.values) { m.removeWhere((k,v)=>v==null); }
    }
    all.removeWhere((k,v)=>v.isEmpty);
    return all;
  }
  void tap(int to) {
    if(winner!=null) return;
    final options=legal;
    if(selected!=null && (options[selected]?.containsKey(to) ?? false)) {
      final captured=options[selected]![to];
      beads[selected!]=0;
      beads[to]=turn;
      if(captured!=null) {
        beads[captured]=0;
        if(moves(to).values.any((v)=>v!=null)) {
          selected=forced=to;
          return;
        }
      }
      turn=-turn;
      selected=forced=null;
      if(!beads.contains(turn) || legal.isEmpty) winner=-turn;
    } else if(options.containsKey(to)) {
      selected=to;
    } else if(forced==null) {
      selected=null;
    }
  }
}

class BeadsPage extends StatefulWidget {
  const BeadsPage({super.key});
  @override
  State<BeadsPage> createState()=>_BeadsPageState();
}
class _BeadsPageState extends State<BeadsPage> {
  final game=_BeadsGame();
  String name(int p)=>p==1 ? 'Player 1 (Red)' : 'Player 2 (Teal)';
  Color color(int p)=>p==1 ? const Color(0xFFF37F89) : const Color(0xFF58DDD0);
  Widget player(int p) => Expanded(child: Container(
    padding:const EdgeInsets.symmetric(horizontal:4,vertical:8),
    decoration:BoxDecoration(
      color:color(p).withValues(alpha:game.turn==p && game.winner==null ? .18 : .06),
      borderRadius:BorderRadius.circular(10),
      border:Border.all(color:game.turn==p && game.winner==null ? color(p) : Colors.transparent)),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      Icon(Icons.circle,size:14,color:color(p)),
      const SizedBox(height:4),
      Text(name(p),textAlign:TextAlign.center,style:TextStyle(color:color(p),fontWeight:FontWeight.bold,fontSize:12)),
      Text('${game.beads.where((b)=>b==p).length} beads',style:const TextStyle(fontSize:12)),
    ]),
  ));
  @override
  Widget build(BuildContext context) {
    final targets=game.legal[game.selected]?.keys.toSet() ?? <int>{};
    final info=Column(mainAxisSize:MainAxisSize.min,children:[
      Semantics(liveRegion:true,child:Text(game.winner!=null ? '${name(game.winner!)} wins!' : '${name(game.turn)}’s turn',
        textAlign:TextAlign.center,
        style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:color(game.winner ?? game.turn)))),
      const SizedBox(height:8),
      Row(children:[player(1),const SizedBox(width:8),player(-1)]),
      const SizedBox(height:8),
      Text(game.forced!=null ? '${name(game.turn)}: continue jumping.' : 'Tap a bead, then a highlighted point.\nCaptures are optional.',
        textAlign:TextAlign.center,style:const TextStyle(fontSize:12,color:Colors.white60)),
      const SizedBox(height:12),
      FilledButton.icon(onPressed:()=>setState(game.reset),icon:const Icon(Icons.refresh),label:const Text('Restart')),
    ]);
    final board=Center(child:AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(context,box) {
      final side=box.maxWidth;
      return GestureDetector(behavior:HitTestBehavior.opaque,onTapUp:(event) {
        var closest=-1;
        var distance=side*.085;
        for(var i=0;i<25;i++) {
          final d=(event.localPosition-_position(i,side)).distance;
          if(d<distance) { closest=i; distance=d; }
        }
        if(closest>=0) setState(()=>game.tap(closest));
      },child:CustomPaint(painter:_BeadsPainter(List.of(game.beads),game.selected,targets)));
    })));
    return Scaffold(appBar:AppBar(title:const Text('12 Beads · Bara Tehni')),
      body:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:LayoutBuilder(builder:(context,box)=>
        box.maxWidth>box.maxHeight
          ? Row(children:[Expanded(child:board),const SizedBox(width:12),Expanded(child:info)])
          : Column(children:[Expanded(child:board),const SizedBox(height:12),info]),
      ))));
  }
}
Offset _position(int i,double side)=>Offset(side*.09,side*.09)+_points[i]*(side*.205);
class _BeadsPainter extends CustomPainter {
  _BeadsPainter(this.beads,this.selected,this.targets);
  final List<int> beads;
  final int? selected;
  final Set<int> targets;
  @override
  void paint(Canvas canvas,Size size) {
    final side=size.width;
    final linePaint=Paint()..color=const Color(0xFFB7A582)..strokeWidth=2;
    for(final edge in _edges) { canvas.drawLine(_position(edge.$1,side),_position(edge.$2,side),linePaint); }
    for(var i=0;i<25;i++) {
      final point=_position(i,side);
      canvas.drawCircle(point,side*.012,Paint()..color=const Color(0xFFB7A582));
      if(targets.contains(i)) canvas.drawCircle(point,side*.035,Paint()..color=const Color(0xFFDBF68E));
      if(beads[i]!=0) {
        canvas.drawCircle(point+Offset(0,side*.008),side*.065,Paint()..color=Colors.black38);
        canvas.drawCircle(point,side*.065,Paint()..color=beads[i]==1 ? const Color(0xFFF37F89) : const Color(0xFF58DDD0));
      }
      if(selected==i) canvas.drawCircle(point,side*.078,Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=3);
    }
  }
  @override
  bool shouldRepaint(covariant _BeadsPainter oldDelegate)=>true;
}
